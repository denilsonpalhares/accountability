class JournalEntriesController < ApplicationController
  def show
    @journal_entry = JournalEntry.find(params[:id])
    @lines = @journal_entry.entry_lines.includes(:account)
  end
end
