import { Router } from "express";
import { dashboardController } from "./dashboard.controller.ts";
import { orderController } from "../order/order.controller.ts";
import { authenticate } from "../../middlewares/authenticate.ts";
import { authorize } from "../../middlewares/authorize.ts";

export const dashboardRoutes = Router();

// Seluruh rute dashboard admin dilindungi oleh middleware otentikasi peran ADMIN
dashboardRoutes.use(authenticate, authorize("ADMIN"));

// Endpoint mengambil data statistik ringkasan dashboard (total pesanan, revenue, dll)
dashboardRoutes.get("/dashboard", dashboardController.getDashboard);
// Endpoint mengambil seluruh transaksi pesanan (untuk tabel pesanan admin)
dashboardRoutes.get("/orders", dashboardController.getAllOrders);
// Endpoint mengubah status transaksi pesanan berdasarkan ID oleh admin
dashboardRoutes.patch("/orders/:id/status", dashboardController.updateOrderStatus);