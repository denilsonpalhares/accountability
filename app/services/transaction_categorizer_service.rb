require 'digest'

class TransactionCategorizerService
  def initialize(file_name)
    @file_name = file_name
    @mapping = load_mapping
    @config = find_mapping
  end

  def categorize(raw_transactions)
    transactions = []

    raw_transactions.each do |raw|
      nature = raw[:raw_nature]

      counter_acc = raw[:txt_counter_account]
      
      # Use mapping only if counter_acc is missing or 'desconhecido'
      if counter_acc.nil? || counter_acc.empty? || counter_acc == "desconhecido"
        desc_counter_acc = find_counter_account(raw[:description])
        detail_counter_acc = find_counter_account(raw[:details])
        counter_acc = desc_counter_acc || detail_counter_acc || counter_acc
      end

      counter_acc = "desconhecido" if counter_acc.nil? || counter_acc.empty?

      main_acc = @config&.dig('account_alias') || 'sicoob'

      transaction_id = raw[:provided_id]
      
      if transaction_id.nil? || transaction_id.empty?
        id_components = [
          raw[:date],
          raw[:description],
          raw[:value],
          nature,
          counter_acc
        ]
        id_components << raw[:details] if raw[:details]
        id_components << raw[:line_index]
        
        transaction_id = Digest::SHA256.hexdigest(id_components.join('|'))[0..12]
      end

      transactions << {
        id: transaction_id,
        date: raw[:date],
        description: raw[:description] || '',
        details: raw[:details] || '',
        document: raw[:document],
        value: raw[:value],
        nature: nature,
        account_alias: main_acc,
        counter_account: counter_acc,
        raw_line: raw[:raw_line],
        cost_center: raw[:cost_center]
      }
    end

    transactions
  end

  private

  def load_mapping
    config_path = Rails.root.join('data', 'config', 'mapping.yml')
    return {} unless File.exist?(config_path)
    YAML.load_file(config_path)
  end

  def find_mapping
    @mapping['mappings']&.find do |m|
      expanded_patterns(m['pattern']).any? do |pattern|
        File.fnmatch(pattern, @file_name, File::FNM_CASEFOLD)
      end
    end
  end

  def expanded_patterns(pattern)
    return [pattern] unless pattern.include?('{') && pattern.include?('}')

    prefix, rest = pattern.split('{', 2)
    choices, suffix = rest.split('}', 2)
    choices.split(',').map { |choice| prefix + choice + suffix }
  end

  def find_counter_account(text)
    return nil unless @mapping['description_mappings']
    return nil if text.nil? || text.empty?

    @mapping['description_mappings'].each do |acc_alias, pattern|
      patterns = Array(pattern)
      return acc_alias if patterns.any? { |p| text.include?(p) }
    end

    nil
  end
end
