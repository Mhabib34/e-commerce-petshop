import { Router } from "express";
import { authRoutes } from "../modules/auth/auth.routes";
import { categoryRoutes } from "../modules/category/category.routes";
import { productRoutes } from "../modules/product/product.routes";
import { cartRoutes } from "../modules/cart/cart.routes";
import { orderRoutes } from "../modules/order/order.routes";
import { dashboardRoutes } from "../modules/dashboard/dashboard.routes";
import { wishlistRoutes } from "../modules/wishlist/wishlist.routes";

// Router utama Express untuk menyatukan seluruh modul rute
export const router = Router();

// Pasang sub-router ke path endpoint masing-masing
router.use("/auth", authRoutes);                  // Modul otentikasi (register, login, me)
router.use("/categories", categoryRoutes);        // Modul manajemen kategori
router.use("/products", productRoutes);            // Modul manajemen produk & varian
router.use("/cart", cartRoutes);                  // Modul manajemen keranjang belanja
router.use("/orders", orderRoutes);                // Modul manajemen pesanan transaksi
router.use("/admin", dashboardRoutes);            // Modul statistik dashboard admin
router.use("/wishlist", wishlistRoutes);          // Modul manajemen wishlist produk