//
//  WeatherRepMenu.swift
//  AirDat
//
//  Created by Yacov Daki on 11/27/26.
//
import SwiftUI

struct WeatherSearchView: View{
    var body: some View{
        titleBar()
        searchBarUI()
    }
}



struct searchBarUI: View {
    @State private var searchText = ""
    @State private var result = "Search an Airport"
    
    var body: some View {
        NavigationStack{
            ScrollView{
                Text(result)
                    .padding()
            }
            .searchable(text: $searchText, prompt: "ICAO code (KMIA)")
            .onSubmit(of: .search){
                Task{
                    await fetchWeather(for: searchText.uppercased())
                }
            }
        }
    }
    func fetchWeather(for code: String) async{
        let urlString = "https://aviationweather.gov/api/data/metar?ids=\(code)&format=raw"
        guard let url = URL(string: urlString) else {
            result = "Bad URL"
            return
        }
        do {
            let (data,_) = try await URLSession.shared.data(from: url)
            let text = String(decoding: data, as: UTF8.self)
            result = text.isEmpty ? "No data found for \(code)" : text
        } catch {
            result = "Error: \(error.localizedDescription)"
        }
        
    }
}

struct titleBar: View {
    var body: some View {
        Text("Airport Weather")
            .dynamicTypeSize(.accessibility3)
            .bold()
            .multilineTextAlignment(.center)
    }
}

#Preview {
    WeatherSearchView()
}
