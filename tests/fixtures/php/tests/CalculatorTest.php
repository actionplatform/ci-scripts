<?php

declare(strict_types=1);

use Fixture\Calculator;
use PHPUnit\Framework\TestCase;

final class CalculatorTest extends TestCase
{
    public function testAddsTwoNumbers(): void
    {
        self::assertSame(5, Calculator::add(2, 3));
    }
}
