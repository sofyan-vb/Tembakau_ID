<?php

namespace App\Http\Requests;

use Illuminate\Contracts\Validation\Validator;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Http\Exceptions\HttpResponseException;
use Symfony\Component\HttpFoundation\Response;

class StoreTransaksiRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    /**
     * @return array<string, mixed>
     */
    public function rules(): array
    {
        $minGross = (float) config('tembakau.berat_kotor_minimum_kg', 2.00);

        return [
            'id_bandol' => ['required', 'integer', 'exists:mitra_bandol,id'],
            'items' => ['required', 'array', 'min:1'],
            'items.*.id_label_karung' => ['nullable', 'integer', 'exists:label_karung,id'],
            'items.*.kode_tali' => ['required', 'string', 'max:30'],
            'items.*.harga_per_kg' => ['nullable', 'integer', 'min:1'],
            'items.*.berat_kotor_kg' => ['required', 'numeric', "gt:{$minGross}"],
            'items.*.penilaian_mutu' => ['nullable', 'array'],
            'items.*.penilaian_mutu.c1_warna' => ['required_with:items.*.penilaian_mutu', 'integer', 'between:1,5'],
            'items.*.penilaian_mutu.c2_kekeringan' => ['required_with:items.*.penilaian_mutu', 'integer', 'between:1,5'],
            'items.*.penilaian_mutu.c3_aroma' => ['required_with:items.*.penilaian_mutu', 'integer', 'between:1,5'],
            'items.*.penilaian_mutu.c4_kerapian' => ['required_with:items.*.penilaian_mutu', 'integer', 'between:1,5'],
        ];
    }

    /**
     * @return array<string, string>
     */
    public function messages(): array
    {
        return [
            'id_bandol.required' => 'Mitra bandol wajib dipilih.',
            'id_bandol.exists' => 'Mitra bandol tidak ditemukan.',
            'items.required' => 'Daftar karung timbangan tidak boleh kosong.',
            'items.min' => 'Minimal harus ada 1 karung tembakau yang ditimbang.',
            'items.*.kode_tali.required' => 'Kode tali wajib diisi pada setiap karung.',
            'items.*.harga_per_kg.min' => 'Harga per kg harus lebih besar dari 0.',
            'items.*.berat_kotor_kg.required' => 'Berat kotor (kg) wajib diisi pada setiap karung.',
            'items.*.berat_kotor_kg.numeric' => 'Berat kotor harus berupa angka.',
            'items.*.berat_kotor_kg.gt' => 'Berat kotor setiap karung harus lebih besar dari 2 kg agar berat bersih tidak nol atau minus.',
            'items.*.id_label_karung.exists' => 'Salah satu label barcode karung tidak terdaftar.',
        ];
    }

    /**
     * Rule 2: Kembalikan HTTP 400 Bad Request saat validasi berat minimum / input gagal.
     */
    protected function failedValidation(Validator $validator): void
    {
        throw new HttpResponseException(response()->json([
            'status' => 'error',
            'message' => $validator->errors()->first(),
            'errors' => $validator->errors(),
        ], Response::HTTP_BAD_REQUEST));
    }
}
