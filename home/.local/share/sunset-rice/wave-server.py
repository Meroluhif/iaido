"""Send cava bar heights to the Sunset Wave widget (127.0.0.1 only).

cava runs only while a widget is connected.
"""
import asyncio
import os

from websockets.asyncio.server import broadcast, serve

CONF = os.path.join(os.path.dirname(os.path.abspath(__file__)), "cava.conf")
clients = set()
wake = asyncio.Event()


async def client(ws):
    clients.add(ws)
    wake.set()
    try:
        await ws.wait_closed()
    finally:
        clients.discard(ws)


async def pump():
    while True:
        await wake.wait()
        wake.clear()
        proc = await asyncio.create_subprocess_exec(
            "cava", "-p", CONF, stdout=asyncio.subprocess.PIPE)
        last = None
        while clients:
            try:
                line = await asyncio.wait_for(proc.stdout.readline(), 5)
            except asyncio.TimeoutError:
                continue
            if not line:
                break
            text = line.decode().strip().strip(";")
            if text != last:
                broadcast(clients, text)
                last = text
        if proc.returncode is None:
            proc.terminate()
        await proc.wait()
        if clients:
            await asyncio.sleep(3)
            wake.set()


def no_browsers(connection, request):
    origin = request.headers.get("Origin", "")
    if origin.startswith(("http://", "https://")) and "127.0.0.1:10855" not in origin:
        return connection.respond(403, "forbidden\n")


async def main():
    async with serve(client, "127.0.0.1", 10855, process_request=no_browsers):
        await pump()


asyncio.run(main())
