import SwiftUI

struct MaterialsView: View {
    @State private var searchText = ""
    
    var body: some View {
        NavigationStack {
            VStack {
                // Поиск
                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(.gray)
                    TextField(NSLocalizedString("Search", comment: ""), text: $searchText)
                        .textFieldStyle(.plain)
                }
                .padding(8)
                .background(Color.gray.opacity(0.1))
                .cornerRadius(8)
                .padding()
                
                // Сетка материалов
                ScrollView {
                    LazyVGrid(columns: [
                        GridItem(.flexible()),
                        GridItem(.flexible()),
                        GridItem(.flexible())
                    ], spacing: 16) {
                        ForEach(0..<12) { index in
                            MaterialCard(title: "Материал \(index + 1)")
                        }
                    }
                    .padding()
                }
            }
            .navigationTitle(NSLocalizedString("Materials", comment: ""))
        }
    }
}

struct MaterialCard: View {
    let title: String
    
    var body: some View {
        VStack {
            RoundedRectangle(cornerRadius: 8)
                .fill(Color.gray.opacity(0.2))
                .frame(height: 120)
                .overlay(
                    Image(systemName: "photo")
                        .font(.system(size: 40))
                        .foregroundColor(.gray)
                )
            
            Text(title)
                .font(.caption)
                .lineLimit(1)
        }
    }
}

#Preview {
    MaterialsView()
}
