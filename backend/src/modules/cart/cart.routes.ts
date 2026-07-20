import { Router } from "express";
import { cartController } from "./cart.controller.ts";
import { authenticate } from "../../middlewares/authenticate.ts";
import { authorize } from "../../middlewares/authorize.ts";

export const cartRoutes = Router();

// Seluruh rute keranjang belanja dilindungi oleh middleware otentikasi peran CUSTOMER
cartRoutes.use(authenticate, authorize("CUSTOMER"));

// Endpoint mengambil item produk di keranjang belanja user aktif
cartRoutes.get("/", cartController.getCart);
// Endpoint menambahkan item produk/varian baru ke keranjang
cartRoutes.post("/", cartController.addItem);
// Endpoint memperbarui jumlah (quantity) item tertentu di dalam keranjang
cartRoutes.put("/:itemId", cartController.updateItem);
// Endpoint menghapus item tertentu dari keranjang belanja
cartRoutes.delete("/:itemId", cartController.deleteItem);