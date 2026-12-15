# encoding: UTF-8
# Lớp observer gốc của SketchUp cho các test giả lập có nạp core/live_sync.rb (qua ui/dialog.rb).
module Sketchup
  %i[EntitiesObserver DefinitionsObserver MaterialsObserver LayersObserver ViewObserver PagesObserver ModelObserver SelectionObserver AppObserver].each do |name|
    const_set(name, Class.new) unless const_defined?(name, false)
  end
end
