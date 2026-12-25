# encoding: UTF-8

module VGD
  module ClaudeChat
    # Đồng hồ của một lượt: lúc bot làm và lúc bot chờ người dùng bấm cho phép được đếm riêng
    class Meter
      def initialize
        @spent = { 'work' => 0.0, 'wait' => 0.0 }
        @phase = 'work'
        @since = now
      end

      def waiting(yes)
        phase = yes ? 'wait' : 'work'
        return if phase == @phase

        @spent = times
        @phase = phase
        @since = now
      end

      def waiting?
        @phase == 'wait'
      end

      # Số giây tới lúc này, theo từng phần
      def times
        @spent.merge(@phase => @spent[@phase] + now - @since)
      end

      # Hãng báo số cộng dồn của cả cuộc trò chuyện thì trừ phần trước lượt này.
      # Không biết phần trước, hoặc số lùi lại (hãng đổi cách tính) thì trả về nil, không đoán
      def self.of_turn(before, totals)
        return unless before

        usage = totals.map { |key, value| [key, value - before[key].to_i] }.to_h
        usage if usage['new'].positive? && usage.values.none?(&:negative?)
      end

      private

      def now
        Process.clock_gettime(Process::CLOCK_MONOTONIC)
      end
    end
  end
end
