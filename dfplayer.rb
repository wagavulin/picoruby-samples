require 'uart'

## Sample usage
# dfp = DFPlayer.new(unit: :RP2040_UART0, txd_pin: 0, rxd_pin: 1)
# dfp.reset
# dfp.set_volume(10)  # set volume to 10 (0-30)
# dfp.play(4)         # play file 4

class DFPlayer
  def initialize(unit: unit, txd_pin: txd_pin, rxd_pin: rxd_pin)
    @uart = UART.new(unit: unit, txd_pin: txd_pin, rxd_pin: rxd_pin, baudrate: 9600)
  end

  def reset
    msg_bytes = [0x0c, 0x01, 0x00, 0x00]
    send_msg_bytes msg_bytes
  end

  # value: 0-30
  def set_volume(value)
    msg_bytes = [0x06, 0x01, 0x00, value]
    send_msg_bytes msg_bytes
  end

  def play(file_num)
    param1 = (file_num >> 8) & 0xFF
    param2 = file_num & 0xFF
    msg_bytes = [0x03, 0x01, param1, param2]
    send_msg_bytes msg_bytes
  end

  def array_to_str(byte_array)
    msg = "a" * byte_array.length
    byte_array.each_with_index{|x, i|
      msg.setbyte(i, x)
    }
    msg
  end

  def send_byte_array(byte_array)
    print("send_byte_array:")
    byte_array.each{|x|
      printf(" %02x", x)
    }
    print("\n")
    msg = array_to_str(byte_array)
    @uart.write msg
  end

  # byte_array: bytes of VER, Len, CMD, Feedback, para1, para2
  def calc_checksum(byte_array)
    sum = 0
    byte_array.each{|x|
      sum += x
    }
    checksum = -sum & 0xFFFF
    byte0 = checksum & 0xFF
    byte1 = (checksum >> 8) & 0xFF
    return [byte1, byte0]
  end

  # msg_bytes: bytes which contains CMD, Feedback, para1 and para2
  # $S, VER, Len, checksum and $O are added in this method
  def send_msg_bytes(msg_bytes)
    msg_bytes.unshift(msg_bytes.length + 2) # add Len
    msg_bytes.unshift(0xff)     # add VER
    # checksum is calculated with VER, Len, CMD, Feedback, para1 and para2
    checksum = calc_checksum(msg_bytes)
    msg_bytes.unshift(0x7e)     # add $S
    msg_bytes.push(checksum[0]) # add checksum
    msg_bytes.push(checksum[1])
    msg_bytes.push(0xef)        # add $O
    send_byte_array msg_bytes
    sleep 1
  end
end
