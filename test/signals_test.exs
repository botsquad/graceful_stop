defmodule GracefulStop.SignalsTest do
  use ExUnit.Case

  # SIGQUIT and SIGUSR1 halt the VM, so those run in a VM of their own.
  defp notify_in_new_vm(signal) do
    code = """
    :gen_event.notify(:erl_signal_server, #{inspect(signal)})
    Process.sleep(1_000)
    IO.puts("still alive")
    """

    System.cmd("mix", ["run", "-e", code],
      env: [{"MIX_ENV", "test"}, {"ERL_CRASH_DUMP_BYTES", "0"}],
      stderr_to_stdout: true
    )
  end

  test "other signals leave the handler installed" do
    :gen_event.notify(:erl_signal_server, :sighup)

    assert GracefulStop.Handler in :gen_event.which_handlers(:erl_signal_server)
    assert GracefulStop.get_status() == :running
  end

  test "SIGQUIT still halts the VM" do
    {output, status} = notify_in_new_vm(:sigquit)

    assert status == 0
    refute output =~ "still alive"
  end

  test "SIGUSR1 still halts the VM with a crash" do
    {output, status} = notify_in_new_vm(:sigusr1)

    assert status != 0
    refute output =~ "still alive"
  end
end
