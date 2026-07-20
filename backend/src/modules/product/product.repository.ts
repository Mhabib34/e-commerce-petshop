import { prisma } from "../../config/prisma.ts";
import type { CreateProductBody, UpdateProductBody, ProductQuery } from "./product.types.ts";

export const productRepository = {
  // Mengambil daftar produk ter-paginasi beserta pencarian teks case-insensitive dan filter kategori
  async findAll(query: ProductQuery) {
    const { search, categoryId, page = 1, limit = 10 } = query;
    const skip = (page - 1) * limit;

    // Susun filter dinamis
    const where = {
      ...(search && {
        name: { contains: search, mode: "insensitive" as const }, // pencarian case-insensitive
      }),
      ...(categoryId && { categoryId }),
      deletedAt: null, // Hanya ambil produk yang tidak di-soft-delete
    };

    // Eksekusi pencarian data dan perhitungan total record secara paralel (Promise.all) untuk efisiensi
    const [items, total] = await Promise.all([
      prisma.product.findMany({
        where,
        include: { category: true, variants: true },
        orderBy: { createdAt: "desc" },
        skip,
        take: limit,
      }),
      prisma.product.count({ where }),
    ]);

    return { items, total, page, limit };
  },

  // Menemukan satu produk aktif berdasarkan ID beserta detail kategori & variannya
  async findById(id: string) {
    return prisma.product.findFirst({
      where: { id, deletedAt: null },
      include: { category: true, variants: true },
    });
  },

  // Menyimpan record produk baru beserta relasi variannya ke database
  async create(data: CreateProductBody, imageUrl?: string) {
    const { variants, ...productData } = data;
    return prisma.product.create({
      data: {
        ...productData,
        price: productData.price,
        imageUrl: imageUrl ?? null,
        variants: variants?.length
          ? { create: variants } // Tulis varian secara nested jika disertakan
          : undefined,
      },
      include: { category: true, variants: true },
    });
  },

  // Memperbarui data produk dan mensinkronisasikan daftar varian produk
  async update(id: string, data: UpdateProductBody, imageUrl?: string) {
    const { variants, ...productData } = data;
    return prisma.product.update({
      where: { id },
      data: {
        ...productData,
        ...(imageUrl !== undefined && { imageUrl }),
        // Lakukan sinkronisasi varian jika data varian dikirim
        ...(variants !== undefined && {
          variants: {
            // Hapus varian lama yang tidak lagi dikirim dari frontend
            deleteMany: {
              id: { notIn: variants.map((v: any) => v.id).filter(Boolean) as string[] },
            },
            // Buat varian baru (yang tidak memiliki ID)
            create: variants.filter((v: any) => !v.id).map((v: any) => ({
              name: v.name,
              price: v.price,
              stock: v.stock,
            })),
            // Update varian yang sudah ada (yang memiliki ID)
            update: variants.filter((v: any) => v.id).map((v: any) => ({
              where: { id: v.id },
              data: {
                name: v.name,
                price: v.price,
                stock: v.stock,
              },
            })),
          },
        }),
      },
      include: { category: true, variants: true },
    });
  },

  // Melakukan penghapusan logis (Soft Delete) dengan mengisi field deletedAt
  async delete(id: string) {
    return prisma.product.update({
      where: { id },
      data: { deletedAt: new Date() },
    });
  },
};