defmodule LoyaltyEngine.RuntimeConfigTest do
  # Not async: the tests change environment variables, which are shared by the
  # whole VM.
  use ExUnit.Case, async: false

  @runtime_config Path.expand("../../../../config/runtime.exs", __DIR__)
  @variables ~w(PGHOST PGPORT PGUSER PGPASSWORD PORT DATABASE_URL SECRET_KEY_BASE POOL_SIZE)

  setup do
    previous = Map.new(@variables, &{&1, System.get_env(&1)})
    on_exit(fn -> Enum.each(previous, &restore_env/1) end)
    Enum.each(@variables, &System.delete_env/1)
  end

  test "[RM_2_2] reads the database port from PGPORT" do
    System.put_env("PGPORT", "6543")

    assert repo_config(:test)[:port] == 6543
  end

  for env <- [:dev, :test] do
    test "[RM_2_2] uses the local database defaults in #{env} when variables are unset" do
      config = repo_config(unquote(env))

      assert config[:hostname] == "localhost"
      assert config[:port] == 5432
      assert config[:username] == "postgres"
      assert config[:password] == "postgres"
    end

    test "[RM_2_2] reads the database connection from the PG variables in #{env}" do
      System.put_env(%{
        "PGHOST" => "db.test",
        "PGPORT" => "6543",
        "PGUSER" => "someone",
        "PGPASSWORD" => "a-password"
      })

      config = repo_config(unquote(env))

      assert config[:hostname] == "db.test"
      assert config[:port] == 6543
      assert config[:username] == "someone"
      assert config[:password] == "a-password"
    end
  end

  test "[RM_2_2] keeps variables that are set but empty" do
    System.put_env(%{"PGHOST" => "", "PGUSER" => "", "PGPASSWORD" => ""})

    config = repo_config(:test)

    assert config[:hostname] == ""
    assert config[:username] == ""
    assert config[:password] == ""
  end

  for port <- [1, 65_535] do
    test "[RM_2_2] accepts #{port} as PGPORT" do
      System.put_env("PGPORT", "#{unquote(port)}")

      assert repo_config(:test)[:port] == unquote(port)
    end
  end

  for value <- ["", "0", "65536", "-1", "abc", "5432abc", " 5432"] do
    test "[RM_2_2] rejects #{inspect(value)} as PGPORT without showing secrets" do
      System.put_env(%{"PGPORT" => unquote(value), "PGPASSWORD" => "a-password"})

      error = assert_raise RuntimeError, fn -> repo_config(:test) end

      assert error.message ==
               "environment variable PGPORT must be an integer between 1 and 65535"
    end
  end

  test "[RM_2_6] does not read PGPORT in production, whatever POOL_SIZE the shell has" do
    put_production_env()
    System.put_env("PGPORT", "abc")

    refute Keyword.has_key?(repo_config(:prod), :port)
  end

  test "[RM_2_6] uses a pool size of 10 in production when POOL_SIZE is unset" do
    put_production_env()

    assert repo_config(:prod)[:pool_size] == 10
  end

  test "[RM_2_6] reads the production pool size from POOL_SIZE" do
    put_production_env()
    System.put_env("POOL_SIZE", "5")

    assert repo_config(:prod)[:pool_size] == 5
  end

  for value <- ["", "0", "-1", "abc", "10abc"] do
    test "[RM_2_6] rejects #{inspect(value)} as POOL_SIZE naming the variable" do
      put_production_env()
      System.put_env("POOL_SIZE", unquote(value))

      assert_raise RuntimeError,
                   "environment variable POOL_SIZE must be a positive integer",
                   fn -> repo_config(:prod) end
    end
  end

  defp put_production_env do
    System.put_env(%{
      "DATABASE_URL" => "ecto://user:pass@db.test/loyalty_engine",
      "SECRET_KEY_BASE" => String.duplicate("a", 64)
    })
  end

  defp repo_config(env) do
    @runtime_config
    |> Config.Reader.read!(env: env)
    |> get_in([:loyalty_engine, LoyaltyEngine.Repo])
  end

  defp restore_env({name, nil}), do: System.delete_env(name)
  defp restore_env({name, value}), do: System.put_env(name, value)
end
