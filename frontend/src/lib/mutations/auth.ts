import { login, register } from '$lib/service/auth.service';
import { createMutation } from '@tanstack/svelte-query';

/**
 * Hook Mutasi untuk pendaftaran akun pengguna baru.
 */
export const useRegister = () =>
	createMutation(() => ({
		mutationFn: register
	}));

/**
 * Hook Mutasi untuk memproses login pengguna ke aplikasi.
 */
export const useLogin = () =>
	createMutation(() => ({
		mutationFn: login,
		onSuccess: () => {
			console.log('Login berhasil');
		},
		onError: (error) => {
			console.log('Login gagal', error);
		}
	}));
