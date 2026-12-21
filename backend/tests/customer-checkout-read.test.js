import test from "node:test";
import assert from "node:assert/strict";
import { randomUUID } from "node:crypto";
import express from "express";
import { sequelize } from "../src/config/database.js";
import { checkoutOutcome } from "../src/modules/shopping/customer-checkout-read.js";
import { createCustomerRouter } from "../src/modules/customers/workspace.routes.js";

const owner=randomUUID(), key=randomUUID(), record=randomUUID();
const customer={ id:owner, active:true, blocked:false, emailVerified:true,
  roles:[{code:"CUSTOMER",active:true}] };
const ctx={auth:{user:customer}};

test("checkout recovery is scoped to authenticated owner and validated UUID; no writes or financial data", async t=>{
  const calls=[];
  t.mock.method(sequelize,"query",async (sql,options)=>{
    calls.push({sql,options});
    assert.match(sql,/WHERE CustomerId=:id AND/);
    assert.deepEqual(options.replacements,{id:owner,key});
    return [{id:record,number:"TEST-1",status:"Pending",paymentStatus:"Pending"}];
  });
  for(const kind of ["booking","order"]){
    const result=await checkoutOutcome(kind,key,ctx);
    assert.deepEqual(result,{found:true,id:record,number:"TEST-1",status:"Pending",paymentStatus:"Pending"});
  }
  assert.ok(calls.every(c=>c.sql.startsWith("SELECT ")));
  const count=calls.length;
  await assert.rejects(()=>checkoutOutcome("other",key,ctx));
  await assert.rejects(()=>checkoutOutcome("order","invalid",ctx));
  await assert.rejects(()=>checkoutOutcome("order",key,{auth:{user:{...customer,roles:[{code:"VENDOR",active:true}]}}}));
  assert.equal(calls.length,count);
});

test("a missing or other-customer checkout has no disclosed record",async t=>{
  t.mock.method(sequelize,"query",async()=>[]);
  assert.deepEqual(await checkoutOutcome("booking",key,ctx),{found:false});
  assert.deepEqual(await checkoutOutcome("order",key,ctx),{found:false});
});

test("customer order pagination is opt-in; the existing website array contract remains unchanged",async t=>{
  const statements=[];
  t.mock.method(sequelize,"query",async(sql,options)=>{
    statements.push({sql,options});
    if(sql.startsWith("SELECT TOP(200)"))return [{id:record,number:"TEST-1",total:100,status:"Pending",paymentStatus:"Pending"}];
    if(sql.startsWith("SELECT COUNT_BIG"))return [{total:3,pending:3}];
    if(sql.startsWith("SELECT o.OrderId AS id"))return [{id:record,number:"TEST-1",total:100,quantity:3,lineCount:2,name:"Wedding clothing",image:"https://example.com/product.jpg",itemVendor:"Test studio",status:"Pending",paymentStatus:"Pending"}];
    return [];
  });
  const app=express();app.use("/api/customer",createCustomerRouter({authenticateRequest:async req=>({user:req.get("x-test-user")==="customer"?customer:null})}));
  const server=app.listen(0,"127.0.0.1");await new Promise(resolve=>server.once("listening",resolve));
  t.after(()=>new Promise(resolve=>server.close(resolve)));
  const base=`http://127.0.0.1:${server.address().port}/api/customer`;
  const headers={"x-test-user":"customer"};
  const legacy=await fetch(`${base}/orders`,{headers}).then(r=>r.json());
  assert.ok(Array.isArray(legacy.data));
  const legacyQuery=statements.find(c=>c.sql.startsWith("SELECT TOP(200)"));
  assert.match(legacyQuery.sql,/o.PaymentStatus='Paid'/);
  const paged=await fetch(`${base}/orders?page=2&pageSize=1&status=Pending&q=MNOR2600005`,{headers}).then(r=>r.json());
  assert.equal(paged.data.page,2);assert.equal(paged.data.pageSize,1);assert.equal(paged.data.total,3);
  assert.equal(paged.data.rows.length,1);
  assert.equal(paged.data.rows[0].name,"Wedding clothing");
  assert.equal(paged.data.rows[0].image,"https://example.com/product.jpg");
  assert.equal(paged.data.rows[0].lineCount,2);
  assert.equal(paged.data.rows[0].quantity,3);
  const pageQuery=statements.find(c=>c.sql.startsWith("SELECT o.OrderId AS id"));
  assert.equal(pageQuery.options.replacements.owner,owner);
  assert.equal(pageQuery.options.replacements.offset,1);
  assert.equal(pageQuery.options.replacements.status,"Pending");
  assert.equal(pageQuery.options.replacements.q,"%MNOR2600005%");
  assert.match(pageQuery.sql,/o.CustomerId=:owner/);
  assert.match(pageQuery.sql,/o.PaymentStatus='Paid'/);
  for (const query of statements.filter(c=>c.sql.startsWith("SELECT COUNT_BIG"))) {
    assert.match(query.sql,/o.PaymentStatus='Paid'/, "totals and Pending statistics must exclude incomplete checkouts");
  }
  assert.match(pageQuery.sql,/COALESCE\(NULLIF\(i.ImageSnapshot,''\),photo.MediaUrl\)/);
  assert.match(pageQuery.sql,/m.UploadStatus='Ready' AND m.DeletedAt IS NULL/);
  assert.match(pageQuery.sql,/WHERE i.OrderId=o.OrderId ORDER BY i.CreatedAt,i.ItemId/);
  assert.equal((await fetch(`${base}/orders?page=0`,{headers})).status,400);
  assert.equal((await fetch(`${base}/checkout-outcomes/order/${key}`)).status,401);
  assert.equal((await fetch(`${base}/checkout-outcomes/unsupported/${key}`,{headers})).status,400);
});
