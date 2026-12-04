<?php

namespace App\Http\Requests;

use Illuminate\Contracts\Validation\Validator;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Http\Exceptions\HttpResponseException;
use Symfony\Component\HttpFoundation\Response;

class StoreBandolRequest extends FormRequest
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
        return [
            'barcode_id' => ['nullable', 'string', 'max:30', 'unique:mitra_bandol,barcode_id'],
            'nama_bandol' => ['required', 'string', 'max:100'],
            'no_hp' => ['nullable', 'string', 'max:25'],
            'asal_daerah' => ['nullable', 'string', 'max:100'],
        ];
    }

    /**
     * @return array<string, string>
     */
    public function messages(): array
    {
        return [
            'nama_bandol.required' => 'Nama bandol wajib diisi.',
            'barcode_id.unique' => 'Barcode ID sudah terdaftar untuk mitra lain.',
        ];
    }

    protected function failedValidation(Validator $validator): void
    {
        throw new HttpResponseException(response()->json([
            'status' => 'error',
            'message' => $validator->errors()->first(),
            'errors' => $validator->errors(),
        ], Response::HTTP_BAD_REQUEST));
    }
}
