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
// Endpoint melakukan simulasi pembayaran pesanan (e-wallet) oleh customer
orderRoutes.post(
  "/:id/pay",
  authenticate,
  authorize("CUSTOMER"),
  orderController.payOrder
);
// Endpoint membatalkan pesanan oleh customer
orderRoutes.post(
  "/:id/cancel",
  authenticate,
  authorize("CUSTOMER"),
  orderController.cancelOrder
);

// Endpoint mengubah metode pembayaran pesanan oleh customer
orderRoutes.put(
  "/:id/payment-method",
  authenticate,
  authorize("CUSTOMER"),
  orderController.updatePaymentMethod
);