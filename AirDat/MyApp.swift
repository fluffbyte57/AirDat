import SwiftUI

@main struct MyApp: App {
    var body: some Scene {
        WindowGroup {
            mainTabs()
        }
    }
}

struct mainTabs: View {
    var body: some View {
        TabView{
            Tab("Runways", systemImage: "road.lanes"){
                ContentView()
            }
            Tab("Weather", systemImage: "cloud.sun"){
                WeatherSearchView()
            }
            Tab("Settings", systemImage: "gearshape"){
                appSettings()
            }
        }
    }
}
