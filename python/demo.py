#!/usr/bin/env python3
"""
Simple demo showing two-way communication between Python XMPP clients
"""

import asyncio
from xmpp_client import XMPPClient


async def alice_sends_to_bob():
    """Demo: Alice sends a message to Bob"""
    print("=== Demo: Alice sends message to Bob ===\n")
    
    alice = XMPPClient('alice@localhost', 'alice123', 
                       'bob@localhost', 'Hello Bob! How are you?')
    
    alice.connect(('localhost', 5222))
    await asyncio.sleep(3)
    alice.disconnect()
    
    print("\nDemo complete!")


async def bob_listens():
    """Demo: Bob listens for messages"""
    print("=== Demo: Bob listening for messages ===\n")
    
    bob = XMPPClient('bob@localhost', 'bob123')
    bob.connect(('localhost', 5222))
    
    print("Bob is listening... (will timeout after 10 seconds)")
    await asyncio.sleep(10)
    
    bob.disconnect()
    print(f"\nBob received {len(bob.messages_received)} message(s)")


async def bidirectional_chat():
    """Demo: Two clients exchanging messages"""
    print("=== Demo: Bidirectional Chat ===\n")
    
    # Alice sends first message
    alice = XMPPClient('alice@localhost', 'alice123',
                       'bob@localhost', 'Hi Bob!')
    alice.connect(('localhost', 5222))
    await asyncio.sleep(2)
    
    # Bob responds
    bob = XMPPClient('bob@localhost', 'bob123',
                     'alice@localhost', 'Hi Alice! Nice to hear from you!')
    bob.connect(('localhost', 5222))
    await asyncio.sleep(2)
    
    # Alice sends another message
    alice.send_message(mto='bob@localhost',
                      mbody='How is your day going?',
                      mtype='chat')
    await asyncio.sleep(2)
    
    # Bob responds again
    bob.send_message(mto='alice@localhost',
                    mbody='Great! Working on some Erlang code.',
                    mtype='chat')
    await asyncio.sleep(2)
    
    alice.disconnect()
    bob.disconnect()
    
    print("\n=== Chat Summary ===")
    print(f"Alice received {len(alice.messages_received)} message(s)")
    print(f"Bob received {len(bob.messages_received)} message(s)")


if __name__ == '__main__':
    import sys
    
    print("\nPython XMPP Demo")
    print("=" * 50)
    print("\nAvailable demos:")
    print("  1. Alice sends to Bob")
    print("  2. Bob listens for messages")
    print("  3. Bidirectional chat")
    print()
    
    choice = input("Select demo (1-3) or press Enter for demo 3: ").strip()
    
    if choice == '1':
        asyncio.run(alice_sends_to_bob())
    elif choice == '2':
        asyncio.run(bob_listens())
    else:
        asyncio.run(bidirectional_chat())
