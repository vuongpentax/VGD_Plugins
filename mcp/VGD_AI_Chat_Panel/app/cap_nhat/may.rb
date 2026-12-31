# encoding: UTF-8
require 'fiddle'

module VGD
  module AiChat
    module Updates
      # SketchUp, 3ds Max, AutoCAD có đang chạy không, kể cả khi chưa nối với khung chat. Đang chạy thì không thay phần của nó.
      module Machine
        PROGRAMS = { 'su' => %w[sketchup.exe], 'max' => %w[3dsmax.exe], 'cad' => %w[acad.exe acadlt.exe] }.freeze
        PTR = Fiddle::TYPE_VOIDP
        INT = Fiddle::TYPE_INT
        # PROCESSENTRY32W trên Windows 64 bit: cỡ, chỗ ghi mã tiến trình, chỗ ghi tên
        ENTRY, PID_AT, NAME_AT = 568, 8, 44
        PROCESSES = 2
        FAILED = 2**64 - 1

        class << self
          # Bài test đổi được
          attr_writer :tester

          # { 'su' => [mã tiến trình...], ... }, chỉ những phần mềm đang chạy
          def running
            found = @tester ? @tester.call : programs
            PROGRAMS.transform_values { |names| found.select { |_, name| names.include?(name.downcase) }.map(&:first) }.reject { |_, pids| pids.empty? }
          end

          private

          def programs
            shot = call('CreateToolhelp32Snapshot', [INT, INT], PTR, PROCESSES, 0).to_i
            raise "Không xem được phần mềm đang chạy (#{Fiddle.win32_last_error})" if [0, -1, FAILED].include?(shot)

            entry = [ENTRY].pack('L').ljust(ENTRY, "\0").b
            list = []
            more = call('Process32FirstW', [PTR, PTR], INT, shot, entry)
            until more.zero?
              list << [entry[PID_AT, 4].unpack1('L'), entry[NAME_AT, 520].force_encoding('UTF-16LE').encode('UTF-8', invalid: :replace, undef: :replace).split("\0").first.to_s]
              more = call('Process32NextW', [PTR, PTR], INT, shot, entry)
            end
            list
          ensure
            call('CloseHandle', [PTR], INT, shot) if shot && ![0, -1, FAILED].include?(shot)
          end

          def call(name, types, result, *args)
            (@functions ||= {})[name] ||= Fiddle::Function.new((@dll ||= Fiddle.dlopen('kernel32'))[name], types, result)
            @functions[name].call(*args)
          end
        end
      end
    end
  end
end
