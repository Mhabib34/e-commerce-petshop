import { Router } from "express";
import { orderController } from "./order.controller.ts";
import { authenticate } from "../../middlewares/authenticate.ts";
import { authorize } from "../../middlewares/authorize.ts";

export const orderRoutes = Router();

// Rute untuk peran CUSTOMER (Pembeli)
// Endpoint mengambil daftar riwayat pesanan milik sendiri
orderRoutes.get(
  "/",
  authenticate,
  authorize("CUSTOMER"),
  orderController.getMyOrders
);
// Endpoint checkout belanja (membuat pesanan dari item keranjang)
orderRoutes.post(
  "/",
  authenticate,
  authorize("CUSTOMER"),
  orderController.checkout
);
// Endpoint beli langsung (checkout langsung satu produk tanpa melalui keranjang)
orderRoutes.post(
  "/direct",
  authenticate,
  authorize("CUSTOMER"),
  orderController.directCheckout
);
// Endpoint mengambil detail pesanan berdasarkan ID transaksi
orderRoutes.get(
  "/:id",
  authenticate,
  authorize("CUSTOMER"),
  orderController.getMyOrderById
);