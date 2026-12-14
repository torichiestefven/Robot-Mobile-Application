import time
import rclpy
from rclpy.node import Node
from std_msgs.msg import Bool
import serial


class ArduinoBridge(Node):
    def __init__(self):
        super().__init__('arduino_bridge')
        self.declare_parameter('port', '/dev/ttyACM0')
        self.declare_parameter('baud', 9600)
        port = self.get_parameter('port').value
        baud = self.get_parameter('baud').value

        self.ser = serial.Serial(port, baud, timeout=1)
        time.sleep(2)  # Arduino reset otomatis saat port dibuka
        self.ser.write(b'0')  # mulai dalam keadaan mati

        self.create_subscription(Bool, '/conveyor_cmd', self.cmd_cb, 10)
        self.get_logger().info(f'Arduino bridge siap di {port}')

    def cmd_cb(self, msg):
        self.ser.write(b'1' if msg.data else b'0')
        self.get_logger().info('Conveyor ON' if msg.data else 'Conveyor OFF')

    def destroy_node(self):
        try:
            self.ser.write(b'0')  # matikan motor saat node berhenti
            self.ser.close()
        except Exception:
            pass
        super().destroy_node()


def main(args=None):
    rclpy.init(args=args)
    node = ArduinoBridge()
    try:
        rclpy.spin(node)
    except KeyboardInterrupt:
        pass
    finally:
        node.destroy_node()
        rclpy.shutdown()


if __name__ == '__main__':
    main()
