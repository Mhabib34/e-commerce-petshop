import type { Request, Response, NextFunction } from "express";
import { wishlistService } from "./wishlist.service";

export const wishlistController = {
  // Get wishlist items
  async getWishlist(req: Request, res: Response, next: NextFunction) {
    try {
      const data = await wishlistService.getWishlist(req.user!.userId);
      res.json({ success: true, data });
    } catch (err) {
      next(err);
    }
  },

  // Add a product to wishlist
  async addToWishlist(req: Request, res: Response, next: NextFunction) {
    try {
      const { productId } = req.body;
      const data = await wishlistService.addToWishlist(req.user!.userId, productId);
      res.status(201).json({
        success: true,
        message: "Berhasil ditambahkan ke wishlist",
        data,
      });
    } catch (err) {
      next(err);
    }
  },

  // Remove a product from wishlist
  async removeFromWishlist(req: Request, res: Response, next: NextFunction) {
    try {
      const productId = req.params["productId"] as string;
      await wishlistService.removeFromWishlist(req.user!.userId, productId);
      res.json({
        success: true,
        message: "Berhasil dihapus dari wishlist",
      });
    } catch (err) {
      next(err);
    }
  },

  // Check wishlist status of a product
  async checkWishlistStatus(req: Request, res: Response, next: NextFunction) {
    try {
      const productId = req.params["productId"] as string;
      const data = await wishlistService.checkWishlistStatus(req.user!.userId, productId);
      res.json({ success: true, data });
    } catch (err) {
      next(err);
    }
  },
};
