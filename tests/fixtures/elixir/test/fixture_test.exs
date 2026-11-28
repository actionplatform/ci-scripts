defmodule FixtureTest do
  use ExUnit.Case, async: true

  test "adds two numbers" do
    assert Fixture.add(2, 3) == 5
  end
end
