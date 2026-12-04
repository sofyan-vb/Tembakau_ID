<?php

namespace Database\Factories;

use App\Models\User;
use Illuminate\Database\Eloquent\Factories\Factory;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Str;

/**
 * @extends Factory<User>
 */
class UserFactory extends Factory
{
    protected static ?string $password;

    /**
     * @return array<string, mixed>
     */
    public function definition(): array
    {
        return [
            'nama' => fake()->name(),
            'username' => fake()->unique()->userName(),
            'password_hash' => static::$password ??= Hash::make('password'),
            'role' => 'petugas',
            'shift' => 'Shift Pagi',
            'remember_token' => Str::random(10),
        ];
    }

    public function pemilik(): static
    {
        return $this->state(fn (array $attributes) => [
            'role' => 'pemilik',
        ]);
    }
}
