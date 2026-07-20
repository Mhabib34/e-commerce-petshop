import { prisma } from "../../config/prisma.ts";

export const cartRepository = {
  // Mengambil satu data keranjang belanja milik user beserta seluruh item di dalamnya (termasuk produk & varian)
  async findCartByUserId(userId: string) {
    return prisma.cart.findUnique({
      where: { userId },
      include: {
        items: {
          include: {
            variant: {
              include: { product: true },
            },
          },
          orderBy: { createdAt: "asc" },
        },
      },
    });
  },

  // Memastikan data keranjang belanja user terbuat di database (create jika belum ada)
  async ensureCart(userId: string) {
    return prisma.cart.upsert({
      where: { userId },
      create: { userId },
      update: {},
    });
  },

  // Mengambil item keranjang belanja spesifik berdasarkan kombinasi cartId dan variantId
  async findCartItem(cartId: string, variantId: string) {
    return prisma.cartItem.findUnique({
      where: { cartId_variantId: { cartId, variantId } },
    });
  },

  // Mengambil item keranjang belanja berdasarkan ID item beserta data parent keranjangnya
  async findCartItemById(itemId: string) {
    return prisma.cartItem.findUnique({
      where: { id: itemId },
      include: { cart: true },
    });
  },

  // Menambahkan item baru ke dalam keranjang, atau menambah kuantitasnya jika item sudah ada (increment)
  async addItem(cartId: string, variantId: string, quantity: number) {
    return prisma.cartItem.upsert({
      where: { cartId_variantId: { cartId, variantId } },
      create: { cartId, variantId, quantity },
      update: { quantity: { increment: quantity } },
    });
  },

  // Memperbarui kuantitas (quantity) spesifik item di keranjang belanja
  async updateItem(itemId: string, quantity: number) {
    return prisma.cartItem.update({
      where: { id: itemId },
      data: { quantity },
    });
  },

  // Menghapus item tertentu dari tabel keranjang belanja
  async deleteItem(itemId: string) {
    return prisma.cartItem.delete({ where: { id: itemId } });
  },

  // Mengosongkan seluruh isi keranjang belanja user
  async clearCart(cartId: string) {
    return prisma.cartItem.deleteMany({ where: { cartId } });
  },
};