import { Router } from "express";
import { productController } from "./product.controller.ts";
import { authenticate } from "../../middlewares/authenticate.ts";
import { authorize } from "../../middlewares/authorize.ts";
import { upload } from "../../middlewares/upload.ts";

export const productRoutes = Router();

// Endpoint publik mendapatkan daftar semua produk
productRoutes.get("/", productController.getAll);
// Endpoint publik mendapatkan data detail satu produk
productRoutes.get("/:id", productController.getById);
// Endpoint membuat produk baru dengan upload file gambar tunggal (hanya ADMIN)
productRoutes.post(
  "/",
  authenticate,
  authorize("ADMIN"),
  upload.single("image"),
  productController.create
);
// Endpoint memperbarui produk beserta upload/penggantian gambar (hanya ADMIN)
productRoutes.put(
  "/:id",
  authenticate,
  authorize("ADMIN"),
  upload.single("image"),
  productController.update
);
// Endpoint menghapus produk (hanya ADMIN)
productRoutes.delete("/:id", authenticate, authorize("ADMIN"), productController.delete);