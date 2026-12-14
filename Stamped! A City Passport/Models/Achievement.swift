import Foundation
import SwiftUI

struct Achievement: Identifiable {
    let id: String
    let title: String
    let description: String
    let icon: String
    let color: Color
    let category: Category
    /// Filled into the title and description, e.g. the conference name in "%@ Road Trip"
    private let formatArgument: String?
    private let _check: (GlobalProgressManager, [CityLocation.City]) -> Bool
    /// For a goal with steps ("Cross all 20 bridges"): how far along it is, shown as 7/20
    private let _progress: ((GlobalProgressManager) -> (done: Int, total: Int))?

    enum Category: String, CaseIterable, Identifiable {
        case all = "All"
        case landmarks = "Landmarks"
        case cities = "Cities"
        case mastery = "Mastery"
        case continents = "Continents"
        case campuses = "Campuses"
        var id: String { rawValue }
        /// The filter chip and card label, in the user's language
        var localizedName: String { NSLocalizedString(rawValue, comment: "Achievement category") }
        var systemIcon: String {
            switch self {
            case .all: return "star"
            case .landmarks: return "building.columns"
            case .cities: return "map"
            case .mastery: return "checkmark.seal"
            case .continents: return "globe"
            case .campuses: return "graduationcap"
            }
        }
    }

    init(id: String, title: String, description: String, icon: String, color: Color, category: Category,
         formatArgument: String? = nil,
         progress: ((GlobalProgressManager) -> (done: Int, total: Int))? = nil,
         check: @escaping (GlobalProgressManager, [CityLocation.City]) -> Bool) {
        self.id = id
        self.title = title
        self.description = description
        self.icon = icon
        self.color = color
        self.category = category
        self.formatArgument = formatArgument
        self._check = check
        self._progress = progress
    }

    /// Steps done and needed, for goals that show their progress; nil for the rest
    func progress(manager: GlobalProgressManager) -> (done: Int, total: Int)? {
        _progress?(manager)
    }

    /// `title` and `description` are English keys; these are what the screen shows.
    var localizedTitle: String { localized(title) }
    var localizedDescription: String { localized(description) }

    private func localized(_ key: String) -> String {
        let text = NSLocalizedString(key, comment: "Achievement")
        guard let formatArgument else { return text }
        return String(format: text, formatArgument)
    }

    /// Campus achievements only see campuses; every other achievement only sees real cities,
    /// so "Fully complete 10 cities" can't be earned with campuses.
    /// (Landmark achievements count every stamp, campus buildings included.)
    func isEarned(manager: GlobalProgressManager, cities: [CityLocation.City]) -> Bool {
        let relevant = cities.filter { category == .campuses ? $0.isCampus : !$0.isCampus }
        return _check(manager, relevant)
    }
}

// MARK: - All Achievements
extension Achievement {
    /// Badges are brand orange; gold marks the mastery ones (style guide color rules)
    static let gold = DS.Palette.gold

    /// Every badge, in screen order. The bridge badge follows the other landmark badges.
    static let allAchievements: [Achievement] = {
        var list = coreAchievements
        let afterLandmarks = (list.lastIndex { $0.category == .landmarks } ?? -1) + 1
        list.insert(contentsOf: bridgeAchievements, at: afterLandmarks)
        return list + conferenceAchievements
    }()

    private static let coreAchievements: [Achievement] = [

        // MARK: Landmarks
        Achievement(id: "first_stamp", title: "First Stamp",
                    description: "Visit your very first landmark",
                    icon: "trophy.fill", color: gold, category: .landmarks) { m, _ in
            m.visitedIDs.count >= 1
        },
        Achievement(id: "on_the_move", title: "On The Move",
                    description: "Visit 10 landmarks",
                    icon: "figure.walk", color: DS.Palette.accent, category: .landmarks) { m, _ in
            m.visitedIDs.count >= 10
        },
        Achievement(id: "passport_regular", title: "Passport Regular",
                    description: "Visit 50 landmarks",
                    icon: "star.fill", color: DS.Palette.accent, category: .landmarks) { m, _ in
            m.visitedIDs.count >= 50
        },
        Achievement(id: "century_club", title: "Century Club",
                    description: "Visit 100 landmarks",
                    icon: "seal.fill", color: DS.Palette.accent, category: .landmarks) { m, _ in
            m.visitedIDs.count >= 100
        },
        Achievement(id: "night_stamper", title: "Night Stamper",
                    description: "Stamp a landmark between midnight and 5am",
                    icon: "moon.stars.fill", color: DS.Palette.accent, category: .landmarks) { m, _ in
            m.visitDates.values.contains { Calendar.current.component(.hour, from: $0) < 5 }
        },
        Achievement(id: "weekend_wanderer", title: "Weekend Wanderer",
                    description: "Stamp a landmark on a Saturday or Sunday",
                    icon: "sun.max.fill", color: DS.Palette.accent, category: .landmarks) { m, _ in
            m.visitDates.values.contains {
                let w = Calendar.current.component(.weekday, from: $0)
                return w == 1 || w == 7
            }
        },

        // MARK: Cities
        Achievement(id: "first_destination", title: "First Destination",
                    description: "Stamp a landmark in any city",
                    icon: "mappin.fill", color: DS.Palette.accent, category: .cities) { m, cities in
            cities.contains { $0.buildings.contains { m.visitedIDs.contains($0.id) } }
        },
        Achievement(id: "multi_city", title: "Multi-City",
                    description: "Stamp landmarks in 5 different cities",
                    icon: "map.fill", color: DS.Palette.accent, category: .cities) { m, cities in
            cities.filter { $0.buildings.contains { m.visitedIDs.contains($0.id) } }.count >= 5
        },
        Achievement(id: "jet_setter", title: "Jet Setter",
                    description: "Stamp landmarks in 15 different cities",
                    icon: "airplane", color: DS.Palette.accent, category: .cities) { m, cities in
            cities.filter { $0.buildings.contains { m.visitedIDs.contains($0.id) } }.count >= 15
        },
        Achievement(id: "world_traveler", title: "World Traveler",
                    description: "Stamp landmarks in 30 different cities",
                    icon: "globe.americas.fill", color: DS.Palette.accent, category: .cities) { m, cities in
            cities.filter { $0.buildings.contains { m.visitedIDs.contains($0.id) } }.count >= 30
        },

        // MARK: Mastery
        Achievement(id: "completionist", title: "Completionist",
                    description: "Collect every stamp in a single city",
                    icon: "checkmark.seal.fill", color: DS.Palette.accent, category: .mastery) { m, cities in
            cities.contains { m.isCityComplete($0) }
        },
        Achievement(id: "triple_crown", title: "Triple Crown",
                    description: "Fully complete 3 cities",
                    icon: "crown.fill", color: gold, category: .mastery) { m, cities in
            cities.filter { m.isCityComplete($0) }.count >= 3
        },
        Achievement(id: "city_master", title: "City Master",
                    description: "Fully complete 10 cities",
                    icon: "rosette", color: DS.Palette.accent, category: .mastery) { m, cities in
            cities.filter { m.isCityComplete($0) }.count >= 10
        },

        // MARK: Continents
        Achievement(id: "bi_continental", title: "Bi-Continental",
                    description: "Stamp landmarks on 2 different continents",
                    icon: "globe", color: DS.Palette.accent, category: .continents) { m, cities in
            Set(cities.filter { $0.buildings.contains { m.visitedIDs.contains($0.id) } }
                .map { $0.country.continent }).count >= 2
        },
        Achievement(id: "old_world", title: "Old World",
                    description: "Stamp landmarks in both Europe and Asia",
                    icon: "building.columns.fill", color: DS.Palette.accent, category: .continents) { m, cities in
            let c = Set(cities.filter { $0.buildings.contains { m.visitedIDs.contains($0.id) } }
                .map { $0.country.continent })
            return c.contains(.europe) && c.contains(.asia)
        },
        Achievement(id: "world_citizen", title: "World Citizen",
                    description: "Stamp landmarks on 4 different continents",
                    icon: "globe.europe.africa.fill", color: DS.Palette.accent, category: .continents) { m, cities in
            Set(cities.filter { $0.buildings.contains { m.visitedIDs.contains($0.id) } }
                .map { $0.country.continent }).count >= 4
        },
        Achievement(id: "around_the_world", title: "Around The World",
                    description: "Stamp landmarks on all 6 continents",
                    icon: "globe.americas.fill", color: DS.Palette.accent, category: .continents) { m, cities in
            let visited = Set(cities.filter { $0.buildings.contains { m.visitedIDs.contains($0.id) } }
                .map { $0.country.continent })
            return CityLocation.Continent.allCases.allSatisfy { visited.contains($0) }
        },
        Achievement(id: "continent_conqueror", title: "Continent Conqueror",
                    description: "Fully complete a city on every continent",
                    icon: "flag.checkered.2.crossed", color: gold, category: .continents) { m, cities in
            let completedContinents = Set(cities.filter { m.isCityComplete($0) }.map { $0.country.continent })
            return CityLocation.Continent.allCases.allSatisfy { completedContinents.contains($0) }
        },

        // MARK: Landmarks — Extra
        Achievement(id: "early_bird", title: "Early Bird",
                    description: "Stamp a landmark before 8am",
                    icon: "sunrise.fill", color: DS.Palette.accent, category: .landmarks) { m, _ in
            m.visitDates.values.contains { Calendar.current.component(.hour, from: $0) < 8 }
        },
        Achievement(id: "frequent_flyer", title: "Frequent Flyer",
                    description: "Stamp 5 landmarks in a single day",
                    icon: "airplane.departure", color: DS.Palette.accent, category: .landmarks) { m, _ in
            let grouped = Dictionary(grouping: m.visitDates.values) {
                Calendar.current.startOfDay(for: $0)
            }
            return grouped.values.contains { $0.count >= 5 }
        },
        Achievement(id: "seasoned_traveler", title: "Seasoned Traveler",
                    description: "Stamp landmarks across 3 different calendar months",
                    icon: "calendar", color: DS.Palette.accent, category: .landmarks) { m, _ in
            Set(m.visitDates.values.map { Calendar.current.component(.month, from: $0) }).count >= 3
        },
        Achievement(id: "new_year_stamp", title: "New Year's Stamp",
                    description: "Stamp a landmark on January 1st",
                    icon: "party.popper.fill", color: DS.Palette.accent, category: .landmarks) { m, _ in
            m.visitDates.values.contains {
                let cal = Calendar.current
                return cal.component(.month, from: $0) == 1 && cal.component(.day, from: $0) == 1
            }
        },
        Achievement(id: "birthday_stamp", title: "Birthday Stamp",
                    description: "Stamp a landmark on your birthday",
                    icon: "gift.fill", color: DS.Palette.accent, category: .landmarks) { m, _ in
            let ts = UserDefaults.standard.double(forKey: "birthdayTimestamp")
            guard ts > 0 else { return false }
            let bday = Date(timeIntervalSince1970: ts)
            let cal = Calendar.current
            let bMonth = cal.component(.month, from: bday)
            let bDay = cal.component(.day, from: bday)
            return m.visitDates.values.contains {
                cal.component(.month, from: $0) == bMonth && cal.component(.day, from: $0) == bDay
            }
        },

        // MARK: Cities — Extra
        Achievement(id: "home_turf", title: "Home Turf",
                    description: "Fully complete any US city",
                    icon: "house.fill", color: DS.Palette.accent, category: .cities) { m, cities in
            cities.filter { $0.country == .unitedStates }.contains { m.isCityComplete($0) }
        },
        Achievement(id: "island_hopper", title: "Island Hopper",
                    description: "Stamp landmarks in Honolulu, Bali, and Zanzibar",
                    icon: "beach.umbrella.fill", color: DS.Palette.accent, category: .cities) { m, _ in
            let islands: [CityLocation.City] = [.honolulu, .bali, .zanzibar]
            return islands.allSatisfy { city in
                city.buildings.contains { m.visitedIDs.contains($0.id) }
            }
        },

        // MARK: Mastery — Extra
        Achievement(id: "halfway_there", title: "Halfway There",
                    description: "Reach 50% completion in any city",
                    icon: "chart.pie.fill", color: DS.Palette.accent, category: .mastery) { m, cities in
            cities.contains { city in
                let total = city.buildings.count
                guard total > 0 else { return false }
                let visited = city.buildings.filter { m.visitedIDs.contains($0.id) }.count
                return visited > 0 && Double(visited) / Double(total) >= 0.5
            }
        },
        Achievement(id: "grand_slam", title: "Grand Slam",
                    description: "Fully complete 25 cities",
                    icon: "trophy.circle.fill", color: gold, category: .mastery) { m, cities in
            cities.filter { m.isCityComplete($0) }.count >= 25
        },
        Achievement(id: "legend", title: "Legend",
                    description: "Collect 500 total stamps",
                    icon: "star.circle.fill", color: DS.Palette.accent, category: .mastery) { m, _ in
            m.visitedIDs.count >= 500
        },

        // MARK: Campuses
        Achievement(id: "campus_tour", title: "Campus Tour",
                    description: "Stamp a building on any campus",
                    icon: "graduationcap.fill", color: DS.Palette.accent, category: .campuses) { m, campuses in
            campuses.contains { $0.buildings.contains { m.visitedIDs.contains($0.id) } }
        },
        Achievement(id: "campus_hopper", title: "Campus Hopper",
                    description: "Stamp buildings on 5 different campuses",
                    icon: "books.vertical.fill", color: DS.Palette.accent, category: .campuses) { m, campuses in
            campuses.filter { $0.buildings.contains { m.visitedIDs.contains($0.id) } }.count >= 5
        },
        Achievement(id: "valedictorian", title: "Valedictorian",
                    description: "Fully complete any campus",
                    icon: "scroll.fill", color: gold, category: .campuses) { m, campuses in
            campuses.contains { m.isCityComplete($0) }
        },
        Achievement(id: "honor_roll", title: "Honor Roll",
                    description: "Fully complete 5 campuses",
                    icon: "rosette", color: DS.Palette.accent, category: .campuses) { m, campuses in
            campuses.filter { m.isCityComplete($0) }.count >= 5
        },

        // MARK: Campus traditions
        Achievement(id: "first_tradition", title: "New Tradition",
                    description: "Do your first campus tradition",
                    icon: "bell.fill", color: DS.Palette.accent, category: .campuses) { m, _ in
            !m.completedTraditionIDs.isEmpty
        },
        Achievement(id: "traditions_keeper", title: "Traditions Keeper",
                    description: "Do every tradition on one campus",
                    icon: "flag.checkered", color: gold, category: .campuses) { m, campuses in
            campuses.contains { campus in
                !campus.traditions.isEmpty && campus.traditions.allSatisfy { m.isTraditionDone($0.id) }
            }
        },
        Achievement(id: "tradition_collector", title: "Tradition Collector",
                    description: "Do 25 campus traditions",
                    icon: "sparkles", color: DS.Palette.accent, category: .campuses) { m, _ in
            m.completedTraditionIDs.count >= 25
        },
    ]

    /// Cross the Bridge: drive across every bridge. Not on Vision Pro, which has no 3D city map.
    static var bridgeAchievements: [Achievement] {
        #if os(visionOS)
        return []
        #else
        let bridgeIDs = BridgeCrossing.bridgeIDs
        let crossed: (GlobalProgressManager) -> Int = { $0.crossedBridgeIDs.intersection(bridgeIDs).count }
        return [
            Achievement(id: "bridge_crosser", title: "Bridge Crosser",
                        description: "Drive across all %@ bridges with Cross the Bridge",
                        icon: "car.side.fill", color: gold, category: .landmarks,
                        formatArgument: String(bridgeIDs.count),
                        progress: { m in (crossed(m), bridgeIDs.count) }) { m, _ in
                !bridgeIDs.isEmpty && crossed(m) >= bridgeIDs.count
            }
        ]
        #endif
    }

    /// One per US conference: stamp a building on every campus in it ("Big Ten Road Trip").
    static let conferenceAchievements: [Achievement] = CampusConference.allCases
        .filter { $0 != .other }
        .map { conference in
            Achievement(id: "conference_\(conference.rawValue)", title: "%@ Road Trip",
                        description: "Stamp a building on every %@ campus",
                        icon: "flag.checkered", color: DS.Palette.accent, category: .campuses,
                        formatArgument: conference.name) { m, campuses in
                let members = campuses.filter { $0.conference == conference }
                return !members.isEmpty && members.allSatisfy { campus in
                    campus.buildings.contains { m.visitedIDs.contains($0.id) }
                }
            }
        }
}
