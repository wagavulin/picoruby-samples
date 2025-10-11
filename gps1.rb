require 'uart'

uart = UART.new(unit: :RP2040_UART0, txd_pin: 0, rxd_pin: 1, baudrate: 9600)

# "dddmm.mmmm" -> "ddd.dddd"
def convert_angle(s)
  # i.e. s = "1234.56789"
  ss = s.split(".")
  s_int = ss[0]          #=> "1234"
  s_int = ("0" * (5 - s_int.length)) + s #=> "01234"
  s_deg = s_int[0,3]     #=> "012"
  deg1 = s_deg.to_i      #=> 12
  s_min1 = s_int[3,2]    #=> "34"
  min1 = s_min1.to_i     #=> 34
  s_frac = ss[1]         #=> "56789"
  s_frac = "0." + s_frac #=> "0.56789"
  min2 = s_frac.to_f     #=> 0.56789
  min = min1 + min2      #=> 34.56789
  deg2 = min / 60
  return deg1 + deg2
end

n = 0
loop do
  if line = uart.gets
    n += 1
    line.chomp!
    #puts "line: " + line
    if line.start_with? "$GPRMC"
      print "GPRMC"
      ss = line.split(",")
      s_raw_utc = ss[1]
      time_utc = "#{s_raw_utc[0,2]}:#{s_raw_utc[2,2]}:#{s_raw_utc[4,2]}"
      s_stat = ss[2]
      if s_stat == "V"
        puts " -> #{time_utc} status=warning"
      else
        s_raw_attitude = ss[3]
        ns = ss[4] # "N"orth or "S"outh
        attitude = convert_angle(s_raw_attitude)
        s_raw_longitude = ss[5]
        longitude = convert_angle(s_raw_longitude)
        ew = ss[6] # "E"ast or "W"est
        printf " ->  #{ns} %.5f  #{ew} %.5f\n", attitude, longitude
      end
    else
      #puts "not GPRMC"
    end
  end
  if n >= 1000
    break
  end
end
