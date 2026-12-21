import test from "node:test";
import assert from "node:assert/strict";
import { fileURLToPath } from "node:url";
import { createServer } from "vite";

test("cart and checkout separate item editing from address collection and order review", async () => {
  const server = await createServer({
    root: fileURLToPath(new URL("../", import.meta.url)),
    server: { middlewareMode: true, hmr: false },
    plugins: [{
      name: "cart-checkout-fixtures", enforce: "pre",
      resolveId(id) {
        if (id === "virtual:cart-checkout-test") return "\0cart-checkout-test";
        if (id.endsWith("/context/AuthContext")) return "\0cart-checkout-auth";
      },
      load(id) {
        if (id === "\0cart-checkout-auth") return `export const useAuth = () => ({ user: { firstName: 'Example', lastName: 'Customer', email: 'customer@example.test', phone: '0123456789' }, notify() {} });`;
        if (id === "\0cart-checkout-test") return `
          import React from 'react';
          import { renderToStaticMarkup } from 'react-dom/server';
          import { createMemoryRouter, RouterProvider } from 'react-router-dom';
          import { CartPage, CartCheckout } from '/src/modules/commerce/CheckoutPages.jsx';
          export function render(fixture, checkout = false) {
            globalThis.__cartCheckoutFixture = fixture;
            globalThis.__cartCheckoutPaths = [];
            const router = createMemoryRouter([
              { path: '/customer/cart', element: React.createElement(CartPage) },
              { path: '/customer/checkout', element: React.createElement(CartCheckout) },
            ], { initialEntries: [checkout ? '/customer/checkout' : '/customer/cart'] });
            const html = renderToStaticMarkup(React.createElement(RouterProvider, { router }));
            return { html, paths: globalThis.__cartCheckoutPaths };
          }
        `;
      },
      transform(code, id) {
        if (!id.replaceAll("\\", "/").endsWith("/customer/components/WorkspaceUI.jsx")) return;
        const start = code.indexOf("export function useCustomerData(");
        const end = code.indexOf("\nexport ", start + 1);
        assert.ok(start >= 0 && end > start);
        return code.slice(0, start) + `export function useCustomerData(path) {
          globalThis.__cartCheckoutPaths.push(path);
          const fixture = globalThis.__cartCheckoutFixture;
          if (path === '/cart') return { data: fixture.cart, loading: fixture.loading || false, error: fixture.error, retry() {} };
          return { data: { rows: fixture.addresses || [] }, loading: false, retry() {} };
        }\n` + code.slice(end);
      },
    }],
  });
  const previousWindow = globalThis.window;
  globalThis.window = { location: { origin: "http://localhost:5173" } };
  try {
    const { render } = await server.ssrLoadModule("virtual:cart-checkout-test");
    const fixture = {
      cart: { lines: [{ id: "product-1", name: "Celebration product", vendor: "Vendor", price: 1000, quantity: 2, stock: 10, minimum: 1, maximum: 10 }], subtotal: 2000 },
      addresses: [{ id: "address-1", fullName: "Example Customer", line1: "10 Example Street", city: "Noida" }],
    };
    const cart = render(fixture);
    assert.ok(cart.html.includes("Your cart"));
    assert.ok(cart.html.includes("Proceed to checkout"));
    assert.ok(cart.html.includes('aria-label="Quantity for Celebration product"'));
    assert.ok(cart.html.includes('aria-label="Remove Celebration product from cart"'));
    assert.ok(!cart.html.includes("Shipping / billing address"));
    assert.ok(!cart.html.includes("Customer details"));
    assert.ok(!cart.html.includes("Review order"));
    assert.ok(!cart.html.includes("Continue to payment"));
    assert.ok(!cart.html.includes('aria-label="Checkout progress"'));
    assert.deepEqual(cart.paths, ["/cart"], "cart must not load addresses");
    const proceed = (html) => html.match(/<button[^>]*>\s*(?:Updating\.\.\.|Proceed to checkout)[\s\S]*?<\/button>/)?.[0];
    assert.ok(proceed(cart.html) && !proceed(cart.html).includes('disabled=""'));

    const checkout = render(fixture, true);
    assert.ok(checkout.html.includes("Checkout"));
    assert.ok(checkout.html.includes("Shipping / billing address"));
    assert.ok(checkout.html.includes("10 Example Street"));
    assert.ok(checkout.html.includes("Customer details"));
    assert.ok(checkout.html.includes("Add new address"));
    assert.ok(checkout.html.includes("Review order"));
    assert.ok(checkout.html.includes('href="/customer/cart"'));
    assert.ok(!checkout.html.includes('aria-label="Quantity for Celebration product"'));
    assert.ok(!checkout.html.includes("Proceed to checkout"));
    assert.ok(!checkout.html.includes("Continue to payment"), "confirmation only appears after server review");
    assert.deepEqual(checkout.paths, ["/cart", "/addresses?pageSize=50"]);
    assert.match(checkout.html, /<button[^>]*disabled=""[^>]*>\s*Review order/);

    const unavailable = render({ ...fixture, cart: { lines: [{ ...fixture.cart.lines[0], unavailable: "Out of stock" }] } });
    assert.ok(proceed(unavailable.html).includes('disabled=""'));
    const refreshing = render({ ...fixture, loading: true });
    assert.ok(proceed(refreshing.html).includes('disabled=""'));
    for (const checkout of [false, true]) {
      const empty = render({ cart: { lines: [] } }, checkout);
      assert.ok(empty.html.includes("Your cart is empty"));
      assert.ok(!empty.html.includes("Proceed to checkout"));
      assert.ok(!empty.html.includes("Review order"));
      assert.ok(!empty.html.includes("Shipping / billing address"));
    }
    const incomplete = render({ cart: { lines: [], pendingCheckout: { id: "saved-checkout", total: 1070 } } });
    assert.ok(incomplete.html.includes("Payment not completed"));
    assert.ok(incomplete.html.includes("Your order has not been placed"));
    assert.ok(incomplete.html.includes('href="/customer/checkout/payment/saved-checkout"'));
    assert.ok(incomplete.html.includes("Resume payment"));
    const failed = render({ error: new Error("Unable to load cart") });
    assert.ok(failed.html.includes("Unable to load cart"));
  } finally {
    delete globalThis.__cartCheckoutFixture;
    delete globalThis.__cartCheckoutPaths;
    if (previousWindow === undefined) delete globalThis.window;
    else globalThis.window = previousWindow;
    await server.close();
  }
});

// Exercise component handlers and effects with retained hook state, without a DOM
// or a real payment provider. Child views are left as JSX elements for inspection.
test("continue to payment opens checkout once and confirms only server-verified payments", async (t) => {
  const server = await createServer({
    root: fileURLToPath(new URL("../", import.meta.url)),
    server: { middlewareMode: true, hmr: false },
    plugins: [{
      name: "order-payment-fixtures", enforce: "pre",
      resolveId(id, importer) {
        if (id.startsWith("virtual:order-payment-")) return "\0" + id.slice("virtual:".length);
        if (!importer?.replaceAll("\\", "/").endsWith("/commerce/CheckoutPages.jsx")) return;
        const fixtures = {
          react: "hooks", "react-router-dom": "router",
          "../../context/AuthContext": "auth",
          "../customer/components/WorkspaceUI": "data",
          "../customer/services/workspace.api": "api",
          "../customer/services/checkout-loader": "loader",
          "./order-live": "live",
          "./CartItem": "view", "../customer/components/CustomerAddressForm": "view",
          "./CustomerOrdersPage": "view", "./PurchaseOrderDetails": "view", "../reviews/Reviews": "view",
        };
        if (fixtures[id]) return `\0order-payment-${fixtures[id]}`;
      },
      load(id) {
        const fixture = "globalThis.__orderPaymentFixture";
        if (id === "\0order-payment-hooks") return `
          export function useState(initial) {
            const f = ${fixture}, index = f.cursor++;
            if (!(index in f.hooks)) f.hooks[index] = typeof initial === 'function' ? initial() : initial;
            return [f.hooks[index], value => { f.hooks[index] = typeof value === 'function' ? value(f.hooks[index]) : value; }];
          }
          export const useRef = value => useState(() => ({current: value}))[0];
          export const useCallback = fn => fn;
          export const useEffect = fn => { ${fixture}.effects.push(fn); };
        `;
        if (id === "\0order-payment-router") return `
          export const Link = 'a';
          export const useNavigate = () => ${fixture}.navigate;
          export const useLocation = () => ${fixture}.location;
          export const useParams = () => ({id: ${fixture}.id});
          export const useSearchParams = () => [new URLSearchParams(), () => {}];
        `;
        if (id === "\0order-payment-auth") return `export const useAuth = () => ({user: {firstName: 'Example', email: 'customer@example.test'}, notify: message => ${fixture}.notices.push(message)});`;
        if (id === "\0order-payment-data") return `export const useCustomerData = () => ${fixture}.data; export const Loading = () => null; export const ErrorView = () => null;`;
        if (id === "\0order-payment-api") return `
          export const save = (...args) => ${fixture}.save(...args);
          export const customerRequest = (...args) => ${fixture}.request(...args);
          export const money = value => 'INR ' + value;
          export const date = value => value;
          export const download = () => {};
        `;
        if (id === "\0order-payment-loader") return `export const loadCheckout = () => ${fixture}.loadCheckout();`;
        if (id === "\0order-payment-live") return "export const useOrderUpdates = () => {};";
        if (id === "\0order-payment-view") return "export default function View() {} export const ReviewForm = View;";
        if (id === "\0order-payment-test") return `
          import {CartFlow, PurchaseOrder} from '/src/modules/commerce/CheckoutPages.jsx';
          export function render(fixture, cart = false) {
            globalThis.__orderPaymentFixture = fixture;
            fixture.cursor = 0;
            fixture.effects = [];
            return cart ? CartFlow({checkout: true}) : PurchaseOrder();
          }
        `;
      },
      transform(code, id) {
        if (id.replaceAll("\\", "/").endsWith("/commerce/CheckoutPages.jsx"))
          return code.replace('from "react"', 'from "virtual:order-payment-hooks"')
            .replace('from "react-router-dom"', 'from "virtual:order-payment-router"')
            + "\nexport {CartFlow};\n";
      },
    }],
  });
  const previousFixture = globalThis.__orderPaymentFixture;
  const previousWindow = globalThis.window;
  try {
    const { render } = await server.ssrLoadModule("virtual:order-payment-test");
    function fixture(options = {}) {
      const f = {
        id: "order-1", hooks: [], effects: [], calls: [], navigations: [], notices: [], opens: 0,
        location: { pathname: "/customer/orders/order-1", state: { openPayment: true } },
        data: { loading: false, data: { id: "order-1", status: "Pending", paymentStatus: "Pending", total: 1070 }, retry() {} },
        async loadCheckout() {},
        async save(path, method, body) {
          f.calls.push({ path, method, body });
          if (path.endsWith("/payment-order")) return { key: "test-key", orderId: "order_Provider", amount: 107000, currency: "INR" };
          return { verified: true };
        },
        async request() { return f.data.data; },
        ...options,
      };
      f.navigate = (path, options) => {
        f.navigations.push({ path, options });
        f.location = { pathname: path, state: options?.state };
      };
      globalThis.window = { Razorpay: class {
        constructor(options) { f.provider = options; }
        on(event, handler) { f.failure = handler; }
        open() { f.opens++; }
      } };
      return f;
    }
    function find(node, predicate) {
      if (!node || typeof node !== "object") return;
      if (predicate(node)) return node;
      for (const child of [node.props?.children].flat(Infinity)) {
        const result = find(child, predicate);
        if (result) return result;
      }
    }
    async function flush() { await new Promise(resolve => setImmediate(resolve)); }
    async function start(f) {
      render(f);
      // Replay effects to model StrictMode; the same intent must open only once.
      const effects = [...f.effects];
      for (const effect of effects) effect();
      for (const effect of effects) effect();
      await flush();
    }
    const event = { preventDefault() {} };

    await t.test("reviewed cart hands its saved order to payment", async () => {
      const f = fixture({ data: { loading: false, data: { lines: [{ id: "product-1", name: "Clothing", price: 1000, quantity: 1 }] } } });
      f.save = async (path, method, body) => {
        f.calls.push({path, method, body});
        return path === "/cart/preview" ? { reviewToken: "review-1", address: {fullName: "Example"}, total: 1070 } : {id: f.id};
      };
      let tree = render(f, true);
      find(tree, node => node.props?.onAddAddress).props.onChange("address-1");
      tree = render(f, true);
      await find(tree, node => node.type === "form").props.onSubmit(event);
      tree = render(f, true);
      find(tree, node => node.props?.type === "checkbox").props.onChange({ target: { checked: true } });
      tree = render(f, true);
      const button = find(tree, node => node.type === "button" && node.props.children?.includes("Continue to payment"));
      assert.equal(button.props.disabled, false);
      await button.props.onClick();
      assert.equal(f.calls.at(-1).path, "/orders");
      assert.equal(f.calls.at(-1).body.termsAccepted, true);
      assert.deepEqual(f.navigations.at(-1), { path: "/customer/checkout/payment/order-1", options: {state: {openPayment: true}} });
    });

    await t.test("checkout opens once and dismissal keeps payment pending", async () => {
      const f = fixture();
      await start(f);
      assert.equal(f.opens, 1);
      assert.equal(f.provider.amount, 107000);
      assert.equal(f.provider.order_id, "order_Provider");
      assert.equal(f.location.state.openPayment, false);
      const view = render(f);
      view.props.children[0].props.onPay();
      await flush();
      assert.equal(f.opens, 1, "busy checkout cannot start a second payment");
      f.provider.modal.ondismiss();
      await flush();
      assert.equal(f.data.data.paymentStatus, "Pending");
      assert.equal(f.notices.length, 0);
      assert.ok(f.hooks.some(value => typeof value === "string" && value.startsWith("Payment not completed. Your order will be placed only after payment is verified.")));
      render(f);
      for (const effect of f.effects) effect();
      await flush();
      assert.equal(f.opens, 1, "refreshing pending order data does not reopen checkout");
    });

    await t.test("verified capture confirms the purchase", async () => {
      const f = fixture();
      await start(f);
      f.request = async () => ({ ...f.data.data, paymentStatus: "Paid" });
      await f.provider.handler({razorpay_order_id: "order_Provider", razorpay_payment_id: "pay_Test", razorpay_signature: "test-signature"});
      await flush();
      assert.equal(f.calls.at(-1).path, "/order-payments/verify");
      assert.deepEqual(f.notices, ["Payment verified. Your purchase is confirmed."]);
      assert.equal(f.navigations.at(-1).path, "/customer/orders");
    });

    await t.test("unverified callbacks and gateway failures never confirm an order", async () => {
      for (const failure of ["pending", "failed", "verification", "load"]) {
        const f = fixture();
        if (failure === "load") f.loadCheckout = async () => { throw new Error("Checkout unavailable"); };
        await start(f);
        if (failure === "failed") f.failure();
        else if (failure !== "load") {
          if (failure === "verification") f.save = async () => { throw new Error("Verification pending"); };
          await f.provider.handler({razorpay_order_id: "order_Provider", razorpay_payment_id: "pay_Test", razorpay_signature: "test-signature"});
        }
        await flush();
        assert.equal(f.notices.length, 0, failure);
        assert.ok(!f.navigations.some(n => n.path === "/customer/orders"), failure);
        if (failure === "load") assert.equal(f.calls.length, 0);
        if (failure === "failed" || failure === "load") {
          render(f).props.children[0].props.onPay();
          await flush();
          if (failure === "failed") {
            assert.equal(f.opens, 2, "failed payment can be retried");
            f.provider.modal.ondismiss();
            await flush();
          }
        }
      }
    });

    await t.test("ordinary order visits and ineligible orders do not open payment", async () => {
      for (const mode of ["visit", "paid", "cancelled", "loading", "wrong-order", "error"]) {
        const f = fixture();
        if (mode === "visit") f.location.state = null;
        if (mode === "paid") f.data.data.paymentStatus = "Paid";
        if (mode === "cancelled") f.data.data.status = "Cancelled";
        if (mode === "loading") f.data.loading = true;
        if (mode === "wrong-order") f.data.data.id = "order-2";
        if (mode === "error") f.data.error = new Error("Unable to load order");
        await start(f);
        assert.equal(f.opens, 0, mode);
        if (mode === "loading") {
          f.data.loading = false;
          await start(f);
          assert.equal(f.opens, 1, "payment waits for owned order data");
          f.provider.modal.ondismiss();
          await flush();
        }
      }
    });
  } finally {
    globalThis.__orderPaymentFixture = previousFixture;
    globalThis.window = previousWindow;
    await server.close();
  }
});
