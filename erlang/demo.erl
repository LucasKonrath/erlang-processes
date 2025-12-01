%% Simple demonstration script for XMPP messaging
-module(demo).
-export([run/0, alice/0, bob/0, chat_demo/0]).

%% Run a simple demo
run() ->
    io:format("~n=== ejabberd Message Passing Demo ===~n~n"),
    
    io:format("This demo shows two clients exchanging messages:~n"),
    io:format("1. Alice sends a message to Bob~n"),
    io:format("2. Bob receives the message~n~n"),
    
    io:format("Starting clients...~n"),
    
    %% Note: In a real scenario, you would run these in separate Erlang nodes
    %% or processes. This is a simplified demonstration.
    
    io:format("~nAlice: Starting client...~n"),
    xmpp_client:start("alice@localhost", "alice123"),
    
    timer:sleep(2000),
    
    io:format("~nAlice: Sending message to Bob...~n"),
    xmpp_client:send_message("bob@localhost", "Hello Bob! This is Alice."),
    
    timer:sleep(1000),
    
    io:format("~nDemo complete!~n"),
    io:format("To run Bob's client in another terminal:~n"),
    io:format("  erl -pa _build/default/lib/*/ebin~n"),
    io:format("  demo:bob().~n~n"),
    
    ok.

%% Start Alice's client
alice() ->
    io:format("Starting Alice's client...~n"),
    xmpp_client:start("alice@localhost", "alice123"),
    io:format("~nAlice is online. You can send messages with:~n"),
    io:format("  xmpp_client:send_message(\"bob@localhost\", \"Your message\").~n~n"),
    io:format("Listening for messages (Ctrl+C to exit)...~n"),
    listen_loop().

%% Start Bob's client
bob() ->
    io:format("Starting Bob's client...~n"),
    xmpp_client:start("bob@localhost", "bob123"),
    io:format("~nBob is online. You can send messages with:~n"),
    io:format("  xmpp_client:send_message(\"alice@localhost\", \"Your message\").~n~n"),
    io:format("Listening for messages (Ctrl+C to exit)...~n"),
    listen_loop().

%% Interactive chat demo
chat_demo() ->
    io:format("~n=== Interactive Chat Demo ===~n"),
    io:format("Enter username (default: alice): "),
    
    Username = case io:get_line("") of
        "\n" -> "alice";
        Input -> string:trim(Input)
    end,
    
    Password = Username ++ "123",
    JID = Username ++ "@localhost",
    
    xmpp_client:start(JID, Password),
    
    io:format("~nYou are now logged in as ~s~n", [JID]),
    io:format("Commands:~n"),
    io:format("  /send <recipient> <message> - Send a message~n"),
    io:format("  /quit - Exit~n~n"),
    
    chat_loop().

%% Helper functions

listen_loop() ->
    case xmpp_client:listen(10000) of
        {ok, From, Body} ->
            io:format("~n[~s] ~s~n> ", [From, Body]),
            listen_loop();
        {error, timeout} ->
            listen_loop()
    end.

chat_loop() ->
    io:format("> "),
    case io:get_line("") of
        "/quit\n" ->
            xmpp_client:stop(),
            io:format("Goodbye!~n"),
            ok;
        Input ->
            process_command(string:trim(Input)),
            chat_loop()
    end.

process_command("/send " ++ Rest) ->
    case string:split(Rest, " ") of
        [Recipient, Message] ->
            xmpp_client:send_message(Recipient, Message),
            io:format("Message sent to ~s~n", [Recipient]);
        _ ->
            io:format("Usage: /send <recipient> <message>~n")
    end;
process_command(_) ->
    io:format("Unknown command. Type /quit to exit.~n").
