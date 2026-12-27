"""Phần nối 3ds Max thật (mcp/VGD_3dsMax_MCP) chạy với 3ds Max giả của chính nó, cho test_links_real.rb.
python dev/max_that.py <thư mục mcp>: in số tiến trình, rồi nhận lệnh ở stdin: co, khong (trả lời câu đang hỏi), muc <mức>, mon (số món), hoi (số câu đang hỏi)."""
import os
import queue
import sys
import threading
import time

root = os.path.join(sys.argv[1], 'VGD_3dsMax_MCP')
sys.path[:0] = [os.path.join(root, 'dev'), os.path.join(root, 'runtime', 'Contents')]
import fake_max  # noqa: E402

RT = fake_max.install()
from vgd_max_mcp import link as linking, scene  # noqa: E402

link = linking.Link(scene.Tools())
link.turn_on()
orders = queue.Queue()
threading.Thread(target=lambda: [orders.put(line.strip()) for line in sys.stdin] and orders.put('thoi') or orders.put('thoi'), daemon=True).start()
print(os.getpid(), flush=True)
while True:
    link.tick()
    time.sleep(0.005)
    if orders.empty():
        continue
    order, _, value = orders.get().partition(' ')
    if order == 'thoi':
        link.shutdown()
        break
    if order in ('co', 'khong'):
        link.answer(link.questions[-1].id, order == 'co')
    elif order == 'muc':
        link.set_level(value)
    print(len(link.questions) if order == 'hoi' else len(RT.nodes), flush=True)
