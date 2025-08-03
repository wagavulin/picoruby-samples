module IRRecv
  class DecodedData
    def initialize(leader_code_times, is_repeat_code, raw_custom_code, raw_data_code)
      @leader_code_time_high = leader_code_times[0]
      @leader_code_time_low = leader_code_times[1]
      @is_repeat_code = is_repeat_code
      @raw_custom_code = raw_custom_code
      @raw_data_code = raw_data_code
      if @is_repeat_code
        @custom_code = nil
        @data_code = nil
      else
        @custom_code = raw_custom_code[0]
        @data_code = raw_data_code[0]
      end
    end
    attr_reader :leader_code_time_high, :leader_code_time_low,
      :is_repeat_code, :raw_custom_code, :raw_data_code,
      :custom_code, :data_code
  end

  def self.get_current_time_ms
    (Time.now).to_f * 1000
  end

  def self.get_current_time_us
    (Time.now).to_f * 1000 * 1000
  end

  def recv(ir_pin, timeout_ms)
    num_read = 68
    times = []
    mode = 0
    is_repeat_code = false

    num_read.times {|i|
      startTime = get_current_time_ms
      loop do
        v = ir_pin.read
        break if v == mode
        if (get_current_time_ms() - startTime) > timeout_ms
          return
        end
      end

      times << get_current_time_us()
      if i == 1
        t = times[1] - times[0]
        return if t < 8000 || t > 10000
      elsif i == 2
        t = times[2] - times[1]
        if t < 2500
          is_repeat_code = true
          break
        end
      end

      if mode == 1
        mode = 0
      else
        mode = 1
      end
    }

    # Decode custom/data code
    def decode(sliced_times)
      code = 0
      8.times {|i|
        t = sliced_times[2*i+2] - sliced_times[2*i]
        if t > 1500
          code |= (1 << i)
        end
      }
      code
    end

    leader_code_times = [
      times[1] - times[0],
      times[2] - times[1],
    ]
    if is_repeat_code
      raw_custom_code = nil
      raw_data_code = nil
    else
      custom_code0 = decode(times[2,17])
      custom_code1 = decode(times[18,17])
      raw_custom_code = [custom_code0, custom_code1]
      data_code0 = decode(times[34,17])
      data_code1 = decode(times[50,17])
      raw_data_code = [data_code0, data_code1]
    end

    DecodedData.new(leader_code_times, is_repeat_code, raw_custom_code, raw_data_code)
  end
end
