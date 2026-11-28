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

struct decodedResult: View {
    var body: some View {
        VStack{
            Text("Hello world")
        }
    }
}

struct searchBarUI: View {
    @State private var searchText = ""
    @AppStorage("ICAOsearchResult") var result = "Search an Airport"
    
    var body: some View {
        NavigationStack{
                    VStack{
                        Text(result)
                    }
                    .padding()
                    .frame(width: 350, height: 100)
                    .background(Color(.secondarySystemBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 15))
                    .shadow(radius: 15)
            decodedResult()
            Spacer()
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
            .padding(.top)
            .dynamicTypeSize(.accessibility3)
            .bold()
            .multilineTextAlignment(.center)
    }
}

#Preview {
    WeatherSearchView()
}
