import { z } from "zod";
import * as repo from "../admin/admin.repository.js";

export const platformFeeAmount = z
  .union([z.number(), z.string().regex(/^\d+(?:\.\d{1,2})?$/)])
  .pipe(z.coerce.number().finite().min(0).max(1e8).multipleOf(0.01));

// A fixed INR charge per booking, including rentals. Purchase orders never use it.
export async function bookingPlatformFee(tx) {
  const [row] = await repo.select(
    "SELECT SettingValue FROM dbo.PlatformSettings WITH(HOLDLOCK) WHERE SettingKey='bookingPlatformFeeAmount'",
    {},
    tx,
  );
  if (!row) return 0;
  const result = platformFeeAmount.safeParse(row.SettingValue);
  if (!result.success)
    throw Object.assign(new Error("Booking platform fee configuration is invalid."), {
      status: 503,
    });
  return result.data;
}
