import { Router } from "express";
import { wishlistController } from "./wishlist.controller";
import { authenticate } from "../../middlewares/authenticate";
import { authorize } from "../../middlewares/authorize";

export const wishlistRoutes = Router();

// Seluruh rute wishlist dilindungi oleh middleware otentikasi peran CUSTOMER
wishlistRoutes.use(authenticate, authorize("CUSTOMER"));

// Mendapatkan list wishlist
wishlistRoutes.get("/", wishlistController.getWishlist);

// Menambahkan ke wishlist
wishlistRoutes.post("/", wishlistController.addToWishlist);

// Memeriksa status wishlist produk
wishlistRoutes.get("/check/:productId", wishlistController.checkWishlistStatus);

// Menghapus dari wishlist
wishlistRoutes.delete("/:productId", wishlistController.removeFromWishlist);
