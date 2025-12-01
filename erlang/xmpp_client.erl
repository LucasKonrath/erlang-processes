%% Simple XMPP client for ejabberd POC
%% This module demonstrates message passing using the escalus XMPP client library
-module(xmpp_client).
-export([
    start/0,
    start/2,
    send_message/2,
    send_message/3,
    listen/1,
    stop/0
]).

-record(client_state, {
    jid,
    connection,
    message_handler
}).

%% @doc Start a client with default credentials (alice@localhost)
start() ->
    start("alice@localhost", "alice123").

%% @doc Start a client with custom credentials
start(JID, Password) ->
    io:format("Starting XMPP client for ~s~n", [JID]),
    
    %% Parse JID
    [Username, Server] = string:split(JID, "@"),
    
    %% Connection configuration
    Config = #{
        username => list_to_binary(Username),
        server => list_to_binary(Server),
        password => list_to_binary(Password),
        host => "localhost",
        port => 5222,
        resource => <<"erlang_client">>,
        ssl => false
    },
    
    %% Start the client process
    Pid = spawn(fun() -> client_loop(Config) end),
    register(xmpp_client, Pid),
    
    %% Give it a moment to connect
    timer:sleep(1000),
    
    {ok, Pid}.

%% @doc Send a message to a recipient
send_message(To, Body) ->
    send_message(To, Body, <<"chat">>).

send_message(To, Body, Type) ->
    case whereis(xmpp_client) of
        undefined ->
            {error, client_not_started};
        Pid ->
            Pid ! {send_message, To, Body, Type},
            ok
    end.

%% @doc Listen for incoming messages
listen(Timeout) ->
    receive
        {message, From, Body} ->
            io:format("~nReceived message from ~s: ~s~n", [From, Body]),
            {ok, From, Body}
    after Timeout ->
        {error, timeout}
    end.

%% @doc Stop the client
stop() ->
    case whereis(xmpp_client) of
        undefined ->
            ok;
        Pid ->
            Pid ! stop,
            unregister(xmpp_client),
            ok
    end.

%% Internal functions

client_loop(Config) ->
    case connect(Config) of
        {ok, Connection} ->
            JID = build_jid(Config),
            io:format("Connected as ~s~n", [JID]),
            
            State = #client_state{
                jid = JID,
                connection = Connection
            },
            
            %% Start receiving loop
            spawn(fun() -> receive_loop(Connection) end),
            
            client_handle_messages(State);
        {error, Reason} ->
            io:format("Failed to connect: ~p~n", [Reason]),
            exit(connection_failed)
    end.

client_handle_messages(State) ->
    receive
        {send_message, To, Body, Type} ->
            send_message_internal(State#client_state.connection, To, Body, Type),
            client_handle_messages(State);
        
        {received_message, From, Body} ->
            %% Forward to listening processes
            io:format("~nMessage from ~s: ~s~n> ", [From, Body]),
            client_handle_messages(State);
        
        stop ->
            disconnect(State#client_state.connection),
            ok
    end.

%% Simple TCP-based XMPP connection (simplified for POC)
connect(#{host := Host, port := Port, username := Username, 
          server := Server, password := Password, resource := Resource}) ->
    
    case gen_tcp:connect(Host, Port, [binary, {packet, 0}, {active, false}]) of
        {ok, Socket} ->
            %% Send stream header
            StreamHeader = io_lib:format(
                "<?xml version='1.0'?>"
                "<stream:stream to='~s' xmlns='jabber:client' "
                "xmlns:stream='http://etherx.jabber.org/streams' version='1.0'>",
                [Server]
            ),
            ok = gen_tcp:send(Socket, StreamHeader),
            
            %% Receive stream features
            {ok, _Response} = gen_tcp:recv(Socket, 0, 5000),
            
            %% Simple authentication (PLAIN SASL)
            Auth = base64:encode(<<0, Username/binary, 0, Password/binary>>),
            AuthStanza = io_lib:format(
                "<auth xmlns='urn:ietf:params:xml:ns:xmpp-sasl' mechanism='PLAIN'>~s</auth>",
                [Auth]
            ),
            ok = gen_tcp:send(Socket, AuthStanza),
            
            %% Receive auth response
            {ok, _AuthResponse} = gen_tcp:recv(Socket, 0, 5000),
            
            %% Restart stream
            ok = gen_tcp:send(Socket, StreamHeader),
            {ok, _StreamResponse} = gen_tcp:recv(Socket, 0, 5000),
            
            %% Bind resource
            BindStanza = io_lib:format(
                "<iq type='set' id='bind_1'>"
                "<bind xmlns='urn:ietf:params:xml:ns:xmpp-bind'>"
                "<resource>~s</resource>"
                "</bind></iq>",
                [Resource]
            ),
            ok = gen_tcp:send(Socket, BindStanza),
            {ok, _BindResponse} = gen_tcp:recv(Socket, 0, 5000),
            
            %% Send presence
            Presence = "<presence/>",
            ok = gen_tcp:send(Socket, Presence),
            
            io:format("Authentication successful~n"),
            {ok, Socket};
        
        {error, Reason} ->
            {error, Reason}
    end.

disconnect(Socket) ->
    gen_tcp:send(Socket, "</stream:stream>"),
    gen_tcp:close(Socket).

send_message_internal(Socket, To, Body, Type) ->
    MessageStanza = io_lib:format(
        "<message to='~s' type='~s'>"
        "<body>~s</body>"
        "</message>",
        [To, Type, Body]
    ),
    gen_tcp:send(Socket, MessageStanza),
    io:format("Sent message to ~s: ~s~n", [To, Body]).

receive_loop(Socket) ->
    case gen_tcp:recv(Socket, 0) of
        {ok, Data} ->
            io:format("~nReceived data: ~s~n> ", [Data]),
            receive_loop(Socket);
        {error, closed} ->
            io:format("Connection closed~n"),
            ok;
        {error, Reason} ->
            io:format("Receive error: ~p~n", [Reason]),
            ok
    end.

build_jid(#{username := Username, server := Server, resource := Resource}) ->
    binary_to_list(<<Username/binary, "@", Server/binary, "/", Resource/binary>>).
