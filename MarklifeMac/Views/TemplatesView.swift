import SwiftUI

// Модель шаблона
struct LabelTemplate: Identifiable {
    let id = UUID()
    let name: String
    let category: TemplateCategory
    let imageName: String
    let width: Double
    let height: Double
}

enum TemplateCategory: String, CaseIterable {
    case type1 = "Категория 1"
    case type2 = "Категория 2"
    case type3 = "Категория 3"
    case type4 = "Категория 4"
    case type5 = "Категория 5"
    case type6 = "Категория 6"
}

struct TemplatesView: View {
    @Environment(\.dismiss) var dismiss
    @State private var selectedCategory: TemplateCategory = .type1
    @State private var searchText = ""
    
    // Шаблоны из Android приложения
    let templates: [LabelTemplate] = [
        // Type 1
        LabelTemplate(name: "Шаблон 1", category: .type1, imageName: "1", width: 40, height: 30),
        LabelTemplate(name: "Шаблон 2", category: .type1, imageName: "2", width: 40, height: 30),
        LabelTemplate(name: "Шаблон 3", category: .type1, imageName: "3", width: 40, height: 30),
        LabelTemplate(name: "Шаблон 4", category: .type1, imageName: "4", width: 40, height: 30),
        LabelTemplate(name: "Шаблон 5", category: .type1, imageName: "5", width: 40, height: 30),
        
        // Type 2
        LabelTemplate(name: "Шаблон 6", category: .type2, imageName: "6", width: 40, height: 30),
        LabelTemplate(name: "Шаблон 7", category: .type2, imageName: "7", width: 40, height: 30),
        LabelTemplate(name: "Шаблон 8", category: .type2, imageName: "8", width: 40, height: 30),
        LabelTemplate(name: "Шаблон 11", category: .type2, imageName: "11", width: 40, height: 30),
        LabelTemplate(name: "Шаблон 12", category: .type2, imageName: "12", width: 40, height: 30),
        
        // Type 3
        LabelTemplate(name: "Шаблон 13", category: .type3, imageName: "13", width: 40, height: 30),
        LabelTemplate(name: "Шаблон 14", category: .type3, imageName: "14", width: 40, height: 30),
        LabelTemplate(name: "Шаблон 15", category: .type3, imageName: "15", width: 40, height: 30),
        LabelTemplate(name: "Шаблон 16", category: .type3, imageName: "16", width: 40, height: 30),
        LabelTemplate(name: "Шаблон 17", category: .type3, imageName: "17", width: 40, height: 30),
        
        // Type 4
        LabelTemplate(name: "Шаблон 18", category: .type4, imageName: "18", width: 40, height: 30),
        LabelTemplate(name: "Шаблон 21", category: .type4, imageName: "21", width: 40, height: 30),
        LabelTemplate(name: "Шаблон 22", category: .type4, imageName: "22", width: 40, height: 30),
        LabelTemplate(name: "Шаблон 23", category: .type4, imageName: "23", width: 40, height: 30),
        LabelTemplate(name: "Шаблон 24", category: .type4, imageName: "24", width: 40, height: 30),
        
        // Type 5
        LabelTemplate(name: "Шаблон 25", category: .type5, imageName: "25", width: 40, height: 30),
        LabelTemplate(name: "Шаблон 26", category: .type5, imageName: "26", width: 40, height: 30),
        LabelTemplate(name: "Шаблон 27", category: .type5, imageName: "27", width: 40, height: 30),
        LabelTemplate(name: "Шаблон 28", category: .type5, imageName: "28", width: 40, height: 30),
        
        // Type 6
        LabelTemplate(name: "Шаблон 3", category: .type6, imageName: "3", width: 40, height: 30),
        LabelTemplate(name: "Шаблон 7", category: .type6, imageName: "7", width: 40, height: 30),
        LabelTemplate(name: "Шаблон 20", category: .type6, imageName: "20", width: 40, height: 30),
        LabelTemplate(name: "Шаблон 22", category: .type6, imageName: "22", width: 40, height: 30),
        LabelTemplate(name: "Шаблон 23", category: .type6, imageName: "23", width: 40, height: 30),
    ]
    
    var filteredTemplates: [LabelTemplate] {
        templates.filter { template in
            template.category == selectedCategory &&
            (searchText.isEmpty || template.name.localizedCaseInsensitiveContains(searchText))
        }
    }
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Поиск
                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(.secondary)
                    
                    TextField("Поиск шаблонов...", text: $searchText)
                        .textFieldStyle(.plain)
                }
                .padding(10)
                .background(Color(NSColor.controlBackgroundColor))
                .cornerRadius(8)
                .padding()
                
                // Категории
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(TemplateCategory.allCases, id: \.self) { category in
                            CategoryButton(
                                title: category.rawValue,
                                isSelected: selectedCategory == category
                            ) {
                                selectedCategory = category
                            }
                        }
                    }
                    .padding(.horizontal)
                }
                .padding(.bottom)
                
                Divider()
                
                // Сетка шаблонов
                ScrollView {
                    LazyVGrid(columns: [
                        GridItem(.adaptive(minimum: 150), spacing: 16)
                    ], spacing: 16) {
                        ForEach(filteredTemplates) { template in
                            TemplateCard(template: template) {
                                // TODO: Открыть редактор с шаблоном
                                print("Selected template: \(template.name)")
                            }
                        }
                    }
                    .padding()
                }
            }
            .navigationTitle("Шаблоны")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Закрыть") {
                        dismiss()
                    }
                }
            }
            .frame(minWidth: 700, minHeight: 600)
        }
    }
}

struct CategoryButton: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline)
                .fontWeight(isSelected ? .semibold : .regular)
                .foregroundColor(isSelected ? .white : .primary)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(isSelected ? Color.accentColor : Color(NSColor.controlBackgroundColor))
                .cornerRadius(20)
        }
        .buttonStyle(.plain)
    }
}

struct TemplateCard: View {
    let template: LabelTemplate
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 12) {
                // Превью шаблона
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color.gray.opacity(0.2))
                    .frame(height: 120)
                    .overlay(
                        Image(systemName: "doc.text.image")
                            .font(.system(size: 40))
                            .foregroundColor(.secondary)
                    )
                
                // Название
                VStack(alignment: .leading, spacing: 4) {
                    Text(template.name)
                        .font(.headline)
                        .foregroundColor(.primary)
                        .lineLimit(1)
                    
                    Text("\(Int(template.width))×\(Int(template.height)) мм")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(12)
            .background(Color(NSColor.controlBackgroundColor))
            .cornerRadius(12)
            .shadow(color: Color.black.opacity(0.05), radius: 4, x: 0, y: 2)
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    TemplatesView()
}
