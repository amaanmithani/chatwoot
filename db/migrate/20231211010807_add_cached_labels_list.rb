class AddCachedLabelsList < ActiveRecord::Migration[7.0]
  def change
    # Column already added before error, skip the rest
    unless column_exists?(:conversations, :cached_label_list)
      add_column :conversations, :cached_label_list, :string
    end
  end
end
