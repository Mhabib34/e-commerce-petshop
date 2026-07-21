export interface CreateOrderBody {
  shippingAddress: string;
  paymentMethod: "COD" | "DUMMY" | "GOPAY" | "OVO" | "DANA" | "SHOPEEPAY";
  cartItemIds?: string[]; // Jika tidak dikirim → checkout SEMUA item di cart
}

export interface DirectCheckoutBody {
  variantId: string;
  quantity: number;
  shippingAddress: string;
  paymentMethod: "COD" | "DUMMY" | "GOPAY" | "OVO" | "DANA" | "SHOPEEPAY";
}

export interface OrderQuery {
  status?: "PENDING" | "DIPROSES" | "SELESAI" | "DIBATALKAN";
  date?: string;
  page?: number;
  limit?: number;
}

export interface UpdateOrderStatusBody {
  status: "PENDING" | "DIPROSES" | "SELESAI" | "DIBATALKAN";
}