import { readFile } from "node:fs/promises";
export async function up(q, transaction) {
  const sql = await readFile(
    new URL("./039-mobile-push.sql", import.meta.url),
    "utf8",
  );
  await q.sequelize.query(sql, { transaction });
}
