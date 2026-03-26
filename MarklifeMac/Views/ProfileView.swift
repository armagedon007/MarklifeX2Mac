import SwiftUI

struct ProfileView: View {
    @EnvironmentObject var appState: AppState
    
    var body: some View {
        NavigationStack {
            List {
                // Профиль пользователя
                Section {
                    HStack(spacing: 16) {
                        Circle()
                            .fill(Color.gray.opacity(0.3))
                            .frame(width: 60, height: 60)
                            .overlay(
                                Image(systemName: "person.fill")
                                    .font(.system(size: 30))
                                    .foregroundColor(.white)
                            )
                        
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Пользователь")
                                .font(.headline)
                            Text("marklife@example.com")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        
                        Spacer()
                        
                        Image(systemName: "chevron.right")
                            .foregroundColor(.gray)
                    }
                    .padding(.vertical, 8)
                }
                
                // Устройства
                Section(NSLocalizedString("Devices", comment: "")) {
                    NavigationLink {
                        DevicesView()
                    } label: {
                        HStack {
                            Image(systemName: "printer.fill")
                                .foregroundColor(.blue)
                            Text(NSLocalizedString("Printer Settings", comment: ""))
                        }
                    }
                    
                    if let device = appState.connectedDevice {
                        HStack {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundColor(.green)
                            Text(device.name)
                                .foregroundColor(.secondary)
                        }
                    }
                }
                
                // Настройки
                Section(NSLocalizedString("Settings", comment: "")) {
                    NavigationLink {
                        SettingsView()
                    } label: {
                        HStack {
                            Image(systemName: "gearshape.fill")
                                .foregroundColor(.gray)
                            Text(NSLocalizedString("Settings", comment: ""))
                        }
                    }
                    
                    HStack {
                        Image(systemName: "globe")
                            .foregroundColor(.gray)
                        Text(NSLocalizedString("Language", comment: ""))
                        Spacer()
                        Text("Русский")
                            .foregroundColor(.secondary)
                    }
                }
                
                // О программе
                Section {
                    HStack {
                        Image(systemName: "info.circle")
                            .foregroundColor(.gray)
                        Text(NSLocalizedString("About", comment: ""))
                        Spacer()
                        Text("v1.1")
                            .foregroundColor(.secondary)
                    }
                }
            }
            .navigationTitle(NSLocalizedString("Me", comment: ""))
        }
    }
}

#Preview {
    ProfileView()
        .environmentObject(AppState())
}
