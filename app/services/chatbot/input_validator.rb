# Normalizes the answer to a "Pergunta" block. Returns nil when the answer is invalid.
class Chatbot::InputValidator
  EMAIL = /\A[^@\s]+@[^@\s]+\.[^@\s]+\z/

  def initialize(validation)
    @validation = validation
  end

  def normalize(input)
    case @validation
    when 'text' then input.presence
    when 'number' then input.gsub(/[^\d,.-]/, '').presence
    when 'cpf' then cpf(input)
    when 'email' then input.downcase if input.match?(EMAIL)
    when 'date' then date(input)
    end
  end

  private

  def cpf(input)
    digits = input.gsub(/\D/, '')
    return unless digits.size == 11 && !digits.match?(/\A(\d)\1{10}\z/)
    return unless [9, 10].all? { |size| check_digit(digits, size) == digits[size].to_i }

    "#{digits[0, 3]}.#{digits[3, 3]}.#{digits[6, 3]}-#{digits[9, 2]}"
  end

  def check_digit(digits, size)
    sum = digits[0, size].chars.each_with_index.sum { |digit, index| digit.to_i * (size + 1 - index) }
    remainder = (sum * 10) % 11
    remainder == 10 ? 0 : remainder
  end

  def date(input)
    Date.strptime(input, '%d/%m/%Y').strftime('%d/%m/%Y')
  rescue Date::Error
    nil
  end
end
