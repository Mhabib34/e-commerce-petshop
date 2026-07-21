import { prisma } from "../../config/prisma";

export const wishlistRepository = {
  // Mencari item wishlist spesifik berdasarkan userId dan productId
  async findUnique(userId: string, productId: string) {
    return prisma.wishlist.findUnique({
      where: {
        userId_productId: {
          userId,
          productId,
        },
      },
    });
  },

  // Mengambil seluruh item wishlist milik user tertentu
  async findByUserId(userId: string) {
    return prisma.wishlist.findMany({
      where: { userId },
      include: {
        product: {
          include: {
            variants: true,
            category: true,
          },
        },
      },
      orderBy: { createdAt: "desc" },
    });
  },

  // Menambahkan item baru ke wishlist
  async create(userId: string, productId: string) {
    return prisma.wishlist.create({
      data: {
        userId,
        productId,
      },
      include: {
        product: true,
      },
    });
  },

  // Menghapus item dari wishlist
  async delete(userId: string, productId: string) {
    return prisma.wishlist.delete({
      where: {
        userId_productId: {
          userId,
          productId,
        },
      },
    });
  },
};
