import { cartRepository } from "./cart.repository.ts";
import { prisma } from "../../config/prisma.ts";
import { NotFoundError } from "../../errors/NotFoundError.ts";
import { ValidationError } from "../../errors/ValidationError.ts";
import { ForbiddenError } from "../../errors/ForbiddenError.ts";
import type { AddToCartBody, UpdateCartItemBody } from "./cart.types.ts";

export const cartService = {
  // Mengambil data keranjang belanja user beserta total harga akumulasinya
  async getCart(userId: string) {
    const cart = await cartRepository.findCartByUserId(userId);
    if (!cart) return { id: null, items: [], total: 0 };

    // Hitung total akumulasi harga semua item belanja di keranjang
    const total = cart.items.reduce((sum, item) => {
      return sum + (Number(item.variant.product.price) + Number(item.variant.price)) * item.quantity;
    }, 0);

    return { ...cart, total };
  },

  // Menambahkan varian produk baru ke keranjang belanja
  async addItem(userId: string, body: AddToCartBody) {
    // Validasi keberadaan varian produk dan ketersediaan stok fisiknya
    const variant = await prisma.productVariant.findUnique({
      where: { id: body.variantId },
    });
    if (!variant) throw new NotFoundError("Varian produk tidak ditemukan");
    if (variant.stock < body.quantity) {
      throw new ValidationError("Stok produk tidak mencukupi");
    }

    // Pastikan user memiliki keranjang belanja (buat keranjang baru jika belum ada)
    const cart = await cartRepository.ensureCart(userId);
    return cartRepository.addItem(cart.id, body.variantId, body.quantity);
  },

  // Memperbarui kuantitas produk yang ada di keranjang belanja
  async updateItem(userId: string, itemId: string, body: UpdateCartItemBody) {
    const item = await cartRepository.findCartItemById(itemId);
    if (!item) throw new NotFoundError("Item keranjang tidak ditemukan");
    // Proteksi keamanan: pastikan item keranjang yang diakses memang milik user yang login
    if (item.cart.userId !== userId) throw new ForbiddenError();

    if (body.quantity <= 0) {
      throw new ValidationError("Jumlah harus lebih dari 0");
    }

    // Validasi ulang kecukupan stok varian produk saat kuantitas diubah
    const variant = await prisma.productVariant.findUnique({
      where: { id: item.variantId },
    });
    if (!variant) throw new NotFoundError("Varian produk tidak ditemukan");
    if (variant.stock < body.quantity) {
      throw new ValidationError("Stok produk tidak mencukupi");
    }

    return cartRepository.updateItem(itemId, body.quantity);
  },

  // Menghapus item dari keranjang belanja
  async deleteItem(userId: string, itemId: string) {
    const item = await cartRepository.findCartItemById(itemId);
    if (!item) throw new NotFoundError("Item keranjang tidak ditemukan");
    if (item.cart.userId !== userId) throw new ForbiddenError();
    await cartRepository.deleteItem(itemId);
  },
};