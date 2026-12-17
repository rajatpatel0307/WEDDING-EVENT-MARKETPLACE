import PDFDocument from "pdfkit";
import { receipt } from "./customer-finance.js";

// Same authorization and verified capture requirement as the existing text receipt.
export async function paymentReceiptPdf(id, ctx) {
  const text = await receipt(id, ctx);
  return new Promise((resolve, reject) => {
    const doc = new PDFDocument({ size: "A4", margin: 45 });
    const chunks = [];
    doc.on("data", (chunk) => chunks.push(chunk));
    doc.on("error", reject);
    doc.on("end", () => resolve(Buffer.concat(chunks)));
    doc.fillColor("#315642").fontSize(20).text("MarryNest");
    doc
      .moveDown()
      .fillColor("#37463d")
      .fontSize(11)
      .text(text.replaceAll("—", "-"), { lineGap: 7 });
    doc.end();
  });
}
