import { categoryRepository } from "./category.repository.ts";
import { NotFoundError } from "../../errors/NotFoundError.ts";
import { ValidationError } from "../../errors/ValidationError.ts";
import type { CreateCategoryBody, UpdateCategoryBody } from "./category.types.ts";

export const categoryService = {
  // Mengambil list semua kategori dari database
  async getAll() {
    return categoryRepository.findAll();
  },

  // Logika bisnis membuat kategori baru
  async create(body: CreateCategoryBody) {
    // Validasi pencegahan penggunaan slug ganda
    const existing = await categoryRepository.findBySlug(body.slug);
    if (existing) {
      throw new ValidationError("Slug already in use");
    }
    return categoryRepository.create(body);
  },

  // Logika bisnis memperbarui kategori
  async update(id: string, body: UpdateCategoryBody) {
    const category = await categoryRepository.findById(id);
    if (!category) throw new NotFoundError("Category not found");

    // Jika terjadi penggantian nama kategori yang mengakibatkan perubahan slug
    if (body.slug && body.slug !== category.slug) {
      const existing = await categoryRepository.findBySlug(body.slug);
      if (existing) throw new ValidationError("Slug already in use");
    }

    return categoryRepository.update(id, body);
  },

  // Logika bisnis menghapus kategori
  async delete(id: string) {
    const category = await categoryRepository.findById(id);
    if (!category) throw new NotFoundError("Category not found");
    await categoryRepository.delete(id);
  },
};