#!/usr/bin/env python3
"""
XMPP Client for ejabberd POC
Demonstrates message passing using the slixmpp library
"""

import asyncio
import logging
from slixmpp import ClientXMPP
from slixmpp.exceptions import IqError, IqTimeout


class XMPPClient(ClientXMPP):
    """
    A simple XMPP client for sending and receiving messages
    """

    def __init__(self, jid, password, recipient=None, message=None):
        super().__init__(jid, password)
        
        self.recipient = recipient
        self.message_to_send = message
        self.messages_received = []
        
        # Event handlers
        self.add_event_handler("session_start", self.start)
        self.add_event_handler("message", self.message)
        
        # Allow insecure connection (for local testing)
        self.ssl_version = None
        self.use_tls = False
        
        # Enable logging
        logging.basicConfig(level=logging.INFO,
                          format='%(levelname)-8s %(message)s')

    async def start(self, event):
        """
        Process the session_start event.
        """
        self.send_presence()
        await self.get_roster()
        
        print(f"\n✓ Connected as {self.boundjid}")
        print(f"✓ Presence sent")
        
        # Send message if specified
        if self.recipient and self.message_to_send:
            self.send_message(mto=self.recipient,
                            mbody=self.message_to_send,
                            mtype='chat')
            print(f"✓ Message sent to {self.recipient}: {self.message_to_send}")
            
            # Give some time for response
            await asyncio.sleep(2)
            
            # Disconnect after sending (for one-shot mode)
            # Comment this out for persistent connection
            # self.disconnect()

    def message(self, msg):
        """
        Process incoming message stanzas.
        """
        if msg['type'] in ('chat', 'normal'):
            sender = msg['from'].bare
            body = msg['body']
            
            print(f"\n📨 Message from {sender}:")
            print(f"   {body}\n")
            
            self.messages_received.append({
                'from': sender,
                'body': body,
                'timestamp': msg['timestamp'] if 'timestamp' in msg else None
            })
            
            # Auto-reply example (uncomment to enable)
            # if "hello" in body.lower():
            #     msg.reply(f"Hello! I'm a bot.").send()


class InteractiveXMPPClient(ClientXMPP):
    """
    Interactive XMPP client for chat sessions
    """

    def __init__(self, jid, password):
        super().__init__(jid, password)
        
        self.add_event_handler("session_start", self.start)
        self.add_event_handler("message", self.message)
        
        self.ssl_version = None
        self.use_tls = False
        
        logging.basicConfig(level=logging.WARNING)

    async def start(self, event):
        """
        Process the session_start event.
        """
        self.send_presence()
        await self.get_roster()
        
        print(f"\n✓ Connected as {self.boundjid.bare}")
        print("\nCommands:")
        print("  /send <recipient> <message> - Send a message")
        print("  /quit - Disconnect and exit")
        print()
        
        # Start interactive input loop
        asyncio.create_task(self.interactive_loop())

    def message(self, msg):
        """
        Process incoming message stanzas.
        """
        if msg['type'] in ('chat', 'normal'):
            sender = msg['from'].bare
            body = msg['body']
            print(f"\n📨 [{sender}] {body}")
            print("> ", end='', flush=True)

    async def interactive_loop(self):
        """
        Handle interactive user input
        """
        loop = asyncio.get_event_loop()
        
        while self.is_connected():
            try:
                # Read input asynchronously
                print("> ", end='', flush=True)
                line = await loop.run_in_executor(None, input)
                
                if line.startswith('/send '):
                    parts = line[6:].split(' ', 1)
                    if len(parts) == 2:
                        recipient, message = parts
                        self.send_message(mto=recipient,
                                        mbody=message,
                                        mtype='chat')
                        print(f"✓ Sent to {recipient}")
                    else:
                        print("Usage: /send <recipient> <message>")
                
                elif line == '/quit':
                    print("Disconnecting...")
                    self.disconnect()
                    break
                
                else:
                    print("Unknown command. Use /send or /quit")
                    
            except EOFError:
                self.disconnect()
                break
            except Exception as e:
                print(f"Error: {e}")


async def send_message(jid, password, recipient, message):
    """
    Send a single message and disconnect
    """
    client = XMPPClient(jid, password, recipient, message)
    
    client.connect(('localhost', 5222))
    await client.disconnected


async def listen_mode(jid, password):
    """
    Listen for messages continuously
    """
    print(f"Starting listener for {jid}...")
    client = XMPPClient(jid, password)
    
    client.connect(('localhost', 5222))
    print("Listening for messages... (Ctrl+C to stop)")
    
    try:
        await client.disconnected
    except KeyboardInterrupt:
        print("\nStopping...")
        client.disconnect()


async def interactive_mode(jid, password):
    """
    Interactive chat session
    """
    client = InteractiveXMPPClient(jid, password)
    client.connect(('localhost', 5222))
    await client.disconnected


def main():
    """
    Main entry point with CLI
    """
    import argparse
    
    parser = argparse.ArgumentParser(
        description='XMPP Client for ejabberd POC',
        formatter_class=argparse.RawDescriptionHelpFormatter,
        epilog="""
Examples:
  # Send a message
  python xmpp_client.py -j alice@localhost -p alice123 -t bob@localhost -m "Hello!"
  
  # Listen for messages
  python xmpp_client.py -j bob@localhost -p bob123 --listen
  
  # Interactive mode
  python xmpp_client.py -j alice@localhost -p alice123 --interactive
        """
    )
    
    parser.add_argument('-j', '--jid', required=True,
                       help='Jabber ID (e.g., alice@localhost)')
    parser.add_argument('-p', '--password', required=True,
                       help='Password')
    parser.add_argument('-t', '--to',
                       help='Recipient JID')
    parser.add_argument('-m', '--message',
                       help='Message to send')
    parser.add_argument('--listen', action='store_true',
                       help='Listen mode - receive messages')
    parser.add_argument('--interactive', action='store_true',
                       help='Interactive chat mode')
    parser.add_argument('-d', '--debug', action='store_true',
                       help='Enable debug logging')
    
    args = parser.parse_args()
    
    if args.debug:
        logging.basicConfig(level=logging.DEBUG)
    
    # Interactive mode
    if args.interactive:
        asyncio.run(interactive_mode(args.jid, args.password))
    
    # Listen mode
    elif args.listen:
        asyncio.run(listen_mode(args.jid, args.password))
    
    # Send message mode
    elif args.to and args.message:
        asyncio.run(send_message(args.jid, args.password, args.to, args.message))
    
    else:
        parser.print_help()
        print("\nError: Please specify either --listen, --interactive, or both --to and --message")


if __name__ == '__main__':
    main()
