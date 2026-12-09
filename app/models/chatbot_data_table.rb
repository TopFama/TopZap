# A small spreadsheet-like table edited inside TopZap (e.g. the store list used by the
# "Lista dinâmica" block). Rows are hashes keyed by column name.
class ChatbotDataTable < ApplicationRecord
  belongs_to :account

  validates :name, presence: true, uniqueness: { scope: :account_id }
  validate :rows_match_columns

  def where_equals(column, value)
    return rows if column.blank?

    rows.select { |row| normalize(row[column]) == normalize(value) }
  end

  def distinct_values(column)
    rows.pluck(column).compact_blank.uniq.sort
  end

  def normalize(value)
    I18n.transliterate(value.to_s).upcase.squish
  end

  private

  def rows_match_columns
    extra = rows.flat_map(&:keys).uniq - columns
    errors.add(:rows, :invalid) if extra.any?
  end
end
