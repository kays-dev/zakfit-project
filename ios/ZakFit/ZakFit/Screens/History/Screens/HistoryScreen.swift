// Historique (onglet 4) : période (Semaine / Mois, ou plage choisie dans le calendrier), 5 graphiques en deux sections (Nutrition, Activité).
// Toucher un jour sur un graphique le met en avant partout ; Semaine et Mois se désélectionnent et le bouton calendrier passe en orange.

import SwiftUI

struct HistoryScreen: View {
    
    @State private var viewModel: HistoryViewModel
    @State private var isCalendarPresented = false
    
    let activityService: any ActivityServicing
    let mealService: any MealServicing
    // Change après chaque ajout (menu « + ») : la période se recharge
    let dataVersion: Int
    
    @ScaledMetric(relativeTo: .body) private var calendarSize = AppToken.Size.touchTarget
    @ScaledMetric(relativeTo: .body) private var calendarIcon = AppToken.Size.iconSmall
    
    init(profileService: any ProfileServicing, activityService: any ActivityServicing, mealService: any MealServicing, dataVersion: Int = 0) {
        
        _viewModel = State(initialValue: HistoryViewModel(profileService: profileService))
        self.activityService = activityService
        self.mealService = mealService
        self.dataVersion = dataVersion
        
    }
    
    var body: some View {
        
        ScrollView(.vertical, showsIndicators: false) {
            
            VStack(alignment: .leading, spacing: Styles.sectionSpacing) {
                
                periodSelector
                
                switch viewModel.loadState {
                    
                case .loading :
                    LoadingView()
                        .padding(.top, Styles.sectionSpacing)
                        
                case .failed(let message) :
                    ErrorStateView(message: message) { Task { await viewModel.load() } }
                    
                case .loaded :
                    if viewModel.isEmpty {
                        
                        EmptyStateView(title: "Rien sur cette période", message: "Note un repas ou une séance : tes graphiques apparaîtront ici.", icon: .chartColumn)
                        
                    } else {
                        
                        nutrition
                        activity
                        
                    }
                    
                }
            
        }
        .padding(.horizontal, Styles.padding)
        .padding(.top, Styles.topPadding)
            .padding(.bottom, Styles.bottomPadding)
            
        }
        .refreshable { await viewModel.load() }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(Styles.background)
        .screenTitle("Historique")
        .sheet(isPresented: $isCalendarPresented) {
            
            PeriodPickerScreen(day: viewModel.pickerDay, period: viewModel.pickerPeriod, activityService: activityService, mealService: mealService, onSelect: { day, period in
                
                Task { await viewModel.select(day: day, period: period) }
                
            }, onToday: {
                
                Task { await viewModel.select(range: .week) }
                
            })
            .presentationDragIndicator(.visible)
            
        }
        // À l'ouverture de l'onglet, puis après chaque ajout
        .task(id: dataVersion) { await viewModel.load() }
        
    }
    
    // « PÉRIODE » : Semaine / Mois, et le bouton calendrier (orange quand une plage ou un jour est choisi)
    private var periodSelector: some View {
        
        VStack(alignment: .leading, spacing: Styles.periodSpacing) {
            
            SectionTitle(title: "Période")
            
            HStack(spacing: Styles.selectorSpacing) {
                
                SegmentedControl(options: HistoryRange.allCases, selection: viewModel.segment, title: \.title) { range in
                    
                    Task { await viewModel.select(range: range) }
                    
                }
                
                Button { isCalendarPresented = true } label: {
                    
                    AppImage.Icon.calendar.image
                        .resizable()
                        .scaledToFit()
                        .frame(width: calendarIcon, height: calendarIcon)
                        .foregroundStyle(viewModel.isCalendarActive ? Styles.calendarActiveIcon : Styles.primaryColor)
                        .frame(width: calendarSize, height: calendarSize)
                        .background {
                            
                            if viewModel.isCalendarActive { Circle().fill(Styles.calendarActiveFill) }
                            
                        }
                        .contentShape(Circle())
                        
                }
                .buttonStyle(.plain)
                .glassEffect(viewModel.isCalendarActive ? .identity : .regular.interactive(), in: Circle())
                .accessibilityLabel("Choisir une période")
                .accessibilityAddTraits(viewModel.isCalendarActive ? .isSelected : [])
                
            }
            
        }
        
    }
    
    // NUTRITION : calories consommées, macros
    private var nutrition: some View {
        
        section("Nutrition") {
            
            HistoryChartCard(icon: .utensils, title: "Calories consommées", tone: .food, legend: legend("consommées", color: Styles.foodColor, hasGoal: !viewModel.calorieGoal.isEmpty)) {
                
                HistoryLineChart(days: viewModel.chartDays, value: \.kcal, goals: viewModel.calorieGoal, color: Styles.foodColor, unit: "kcal", selectedIndex: viewModel.selectedIndex, tooltip: viewModel.calorieTooltip) { index in
                    
                    viewModel.touch(index: index)
                    
                }
                
            }
            
            HistoryChartCard(icon: .salad, title: viewModel.macrosTitle, tone: .food) {
                
                VStack(spacing: Styles.macroSpacing) {
                    
                    ForEach(viewModel.macros) { macro in
                        
                        MacroBar(title: macro.title, progress: macro.progress, value: macro.text, layout: .normal)
                        
                    }
                    
                }
                
            }
            
        }
        
    }
    
    // ACTIVITÉ : minutes, calories brûlées en cumul, séances par type
    private var activity: some View {
        
        section("Activité") {
            
            HistoryChartCard(icon: .activity, title: "Minutes d'activité", tone: .activity, legend: legend("minutes", color: Styles.activityColor, hasGoal: !viewModel.minutesGoal.isEmpty)) {
                
                HistoryBarChart(days: viewModel.chartDays, goals: viewModel.minutesGoal, selectedIndex: viewModel.selectedIndex, tooltip: viewModel.minutesTooltip) { index in
                    
                    viewModel.touch(index: index)
                    
                }
                
            }
            
            HistoryChartCard(icon: .flame, title: "Calories brûlées · cumul", tone: .activity, legend: legend("kcal brûlées", color: Styles.activityColor, hasGoal: viewModel.burnedGoal != nil)) {
                
                HistoryLineChart(days: viewModel.chartDays, value: { Double($0.burnedTotal) }, goals: viewModel.burnedGoal.map { [$0] } ?? [], color: Styles.activityColor, unit: "kcal", selectedIndex: viewModel.selectedIndex, tooltip: viewModel.burnedTooltip) { index in
                    
                    viewModel.touch(index: index)
                    
                }
                
            }
            
            HistoryChartCard(icon: .calendarCheck, title: viewModel.sessionsTitle, tone: .activity) {
                
                if viewModel.typeSlices.isEmpty {
                    
                    Text("Aucune séance sur cette période.")
                        .zakfitFont(Styles.emptyFont)
                        .foregroundStyle(Styles.secondaryColor)
                        
                } else {
                    
                    SessionsDonut(slices: viewModel.typeSlices, minutes: viewModel.typesMinutesText, sessions: viewModel.typesSessionsText)
                    
                }
                
            }
            
        }
        
    }
    
    // Titre de section, puis ses cartes
    private func section(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        
        VStack(alignment: .leading, spacing: Styles.sectionTitleSpacing) {
            
            SectionTitle(title: title)
            
            VStack(spacing: Styles.cardSpacing) { content() }
            
        }
        
    }
    
    // Légende : la série, puis « objectif » s'il y en a un sur la période
    private func legend(_ title: String, color: Color, hasGoal: Bool) -> [ChartLegendItem] {
        
        [ChartLegendItem(title: title, kind: .series(color))] + (hasGoal ? [ChartLegendItem(title: "objectif", kind: .goal)] : [])
        
    }
    
}

fileprivate struct Styles {
    
    static let sectionSpacing = AppToken.Spacing.xl5
    static let sectionTitleSpacing = AppToken.Spacing.s
    static let periodSpacing = AppToken.Spacing.xl2
    static let selectorSpacing = AppToken.Spacing.xs
    static let cardSpacing = AppToken.Spacing.l
    static let macroSpacing = AppToken.Spacing.s
    static let padding = AppToken.Spacing.xl3
    // 32 visibles entre la ligne du titre et le contenu (maquettes) : la barre native compte déjà une dizaine de points
    static let topPadding = AppToken.Spacing.xl4
    // Place de la barre d'onglets sous la dernière carte
    static let bottomPadding = AppToken.Size.tabBar + AppToken.Spacing.xl5
    static let background = AppColor.Background.base
    static let foodColor = AppColor.Food.graphic
    static let activityColor = AppColor.Activity.graphic
    static let primaryColor = AppColor.Text.primary
    static let secondaryColor = AppColor.Text.secondary
    static let calendarActiveFill = AppColor.Accent.graphic
    static let calendarActiveIcon = AppColor.Accent.on
    static let emptyFont = AppFont.Text.footnote
    
}

#Preview {
    
    NavigationStack { HistoryScreen(profileService: PreviewProfileService(), activityService: PreviewActivityService(), mealService: PreviewMealService()) }
    
}
