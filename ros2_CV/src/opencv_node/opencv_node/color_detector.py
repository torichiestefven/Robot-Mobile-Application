import rclpy
from rclpy.node import Node
from sensor_msgs.msg import Image
from cv_bridge import CvBridge
import cv2
import numpy as np

class ColorDetector(Node):
    def __init__(self):
        super().__init__('color_detector')
        self.bridge = CvBridge()
        self.kernel = np.ones((5,5),np.uint8)

        #parameter warna
        self.declare_parameter('lower_green', [35, 50, 50])
        self.declare_parameter('upper_green', [85, 255, 255])
        self.declare_parameter('lower_red1', [0, 120, 70])
        self.declare_parameter('upper_red1', [10, 255, 255])
        self.declare_parameter('lower_red2', [170, 120, 70])
        self.declare_parameter('upper_red2', [179, 255, 255])
        self.declare_parameter('min_area', 500)

        self.sub = self.create_subscription(
            Image, '/image_raw', self.callback, 10)
        self.pub = self.create_publisher(Image, '/color_detector/image', 10)
        self.pub_mask = self.create_publisher(Image, '/color_detector/mask', 10)
        self.pub_mask_red = self.create_publisher(Image, '/color_detector/mask_red', 10)

        self.get_logger().info('Color Detector don, waiting for /image_raw ...')
    def detect(self, hsv, ranges, min_area):
    # Gabungkan semua range (merah punya 2, hijau 1)
        mask = None
        for lower, upper in ranges:
            m = cv2.inRange(hsv, np.array(lower), np.array(upper))
            mask = m if mask is None else cv2.bitwise_or(mask, m)

        morph_frame = cv2.morphologyEx(mask, cv2.MORPH_OPEN, np.array([5, 5]))
        morph_frame = cv2.morphologyEx(morph_frame, cv2.MORPH_CLOSE, np.array([5, 5]))

        contours, _ = cv2.findContours(morph_frame, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)

        areas = [cv2.contourArea(c) for c in contours]
        box = None
        if len(areas) > 0:
            areas = [cv2.contourArea(c) for c in contours]
            idx = int(np.argmax(areas))
            if areas[idx] > min_area:
                box = cv2.boundingRect(contours[idx])
        return mask, box
    
    def callback(self, msg):
        min_area = self.get_parameter('min_area').value

        green_ranges = [(
            self.get_parameter('lower_green').value,
            self.get_parameter('upper_green').value,
        )]
        red_ranges = [
            (self.get_parameter('lower_red1').value, self.get_parameter('upper_red1').value),
            (self.get_parameter('lower_red2').value, self.get_parameter('upper_red2').value),
        ]

        frame = self.bridge.imgmsg_to_cv2(msg, 'bgr8')

        blur = cv2.blur(frame, (11, 11))
        hsv = cv2.cvtColor(blur, cv2.COLOR_BGR2HSV)

        mask_green, box_green = self.detect(hsv, green_ranges, min_area)
        mask_red, box_red = self.detect(hsv, red_ranges, min_area)

        # Gambar kotak: BGR hijau = (0,255,0), merah = (0,0,255)
        if box_green is not None:
            x, y, w, h = box_green
            cv2.rectangle(frame, (x, y), (x + w, y + h), (0, 255, 0), 2)
            cv2.putText(frame, 'HIJAU', (x, y - 8),
                        cv2.FONT_HERSHEY_SIMPLEX, 0.6, (0, 255, 0), 2)

        if box_red is not None:
            x, y, w, h = box_red
            cv2.rectangle(frame, (x, y), (x + w, y + h), (0, 0, 255), 2)
            cv2.putText(frame, 'MERAH', (x, y - 8),
                        cv2.FONT_HERSHEY_SIMPLEX, 0.6, (0, 0, 255), 2)

        # Publish hasil
        out = self.bridge.cv2_to_imgmsg(frame, 'bgr8')
        out.header = msg.header
        self.pub.publish(out)

        out_green = self.bridge.cv2_to_imgmsg(mask_green, 'mono8')
        out_green.header = msg.header
        self.pub_mask.publish(out_green)

        out_red = self.bridge.cv2_to_imgmsg(mask_red, 'mono8')
        out_red.header = msg.header
        self.pub_mask_red.publish(out_red)

def main(args=None):
    rclpy.init(args=args)
    node = ColorDetector()
    try:
        rclpy.spin(node)
    except KeyboardInterrupt:
        pass
    finally:
        node.destroy_node()
        rclpy.shutdown()


if __name__ == '__main__':
    main()    