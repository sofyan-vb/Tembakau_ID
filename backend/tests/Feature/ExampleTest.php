<?php

namespace Tests\Feature;

// use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class ExampleTest extends TestCase
{
    /**
     * A basic test example.
     */
    public function test_the_application_returns_a_successful_response(): void
    {
        $response = $this->get('/');

        $response->assertStatus(200);
    }

    public function test_api_root_returns_health_and_endpoints_json(): void
    {
        $this->get('/api')
            ->assertOk()
            ->assertJsonPath('status', 'success')
            ->assertJsonPath('service', 'TembakauID Backend REST API');
    }
}
