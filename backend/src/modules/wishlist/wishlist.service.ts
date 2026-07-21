import { wishlistRepository } from "./wishlist.repository";
import { prisma } from "../../config/prisma";
import { NotFoundError } from "../../errors/NotFoundError";
import { ValidationError } from "../../errors/ValidationError";

export const wishlistService = {
  // Mendapatkan seluruh daftar produk di wishlist milik user
  async getWishlist(userId: string) {
    const items = await wishlistRepository.findByUserId(userId);
    return items.map((item) => item.product);
  },

  // Menambahkan produk ke wishlist
  async addToWishlist(userId: string, productId: string) {
    if (!productId) {
      throw new ValidationError("ID produk wajib diisi");
    }

    const product = await prisma.product.findUnique({
      where: { id: productId },
    });

    if (!product || product.deletedAt) {
      throw new NotFoundError("Produk tidak ditemukan");
    }

    const existing = await wishlistRepository.findUnique(userId, productId);
    if (existing) {
      throw new ValidationError("Produk sudah ada di wishlist");
    }

    return wishlistRepository.create(userId, productId);
  },

  // Menghapus produk dari wishlist
  async removeFromWishlist(userId: string, productId: string) {
    const existing = await wishlistRepository.findUnique(userId, productId);
    if (!existing) {
      throw new NotFoundError("Produk tidak ditemukan di wishlist");
    }

    await wishlistRepository.delete(userId, productId);
    return { success: true };
  },

  // Memeriksa status wishlist suatu produk
  async checkWishlistStatus(userId: string, productId: string) {
    const existing = await wishlistRepository.findUnique(userId, productId);
    return { isWishlisted: !!existing };
  },
};
