// Historique (onglet 4) : période sous le titre (semaine en cours par défaut, « Aujourd'hui » pour y revenir), 5 graphiques en deux sections (Nutrition, Activité).
// Le calendrier en haut à droite (modale « Choisir une période ») passe en orange quand une période ou un jour est choisi ; toucher un jour sur un graphique le met en avant partout.

import SwiftUI

struct HistoryScreen: View {
    
    @State private var viewModel: HistoryViewModel
    @State private var isCalendarPresented = false
    
    let activityService: any ActivityServicing
    let mealService: any MealServicing
    // Change après chaque ajout (menu « + ») : la période se recharge
    let dataVersion: Int
    
    init(profileService: any ProfileServicing, activityService: any ActivityServicing, mealService: any MealServicing, dataVersion: Int = 0) {
        
        _viewModel = State(initialValue: HistoryViewModel(profileService: profileService))
        self.activityService = activityService
        self.mealService = mealService
        self.dataVersion = dataVersion
        
    }
    
    var body: some View {
        
        ScrollView(.vertical, showsIndicators: false) {
            
            VStack(alignment: .leading, spacing: Styles.sectionSpacing) {
                
                periodLine
                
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
        .toolbar {
            
            // Bouton natif en verre, comme sur Activités ; orange (verre teinté) quand une période ou un jour est choisi
            ToolbarItem(placement: .topBarTrailing) {
                
                if viewModel.isCalendarActive {
                    
                    calendarButton
                        .buttonStyle(.glassProminent)
                        .tint(Styles.calendarActiveColor)
                        .accessibilityAddTraits(.isSelected)
                        
                } else {
                    
                    calendarButton
                        .tint(Styles.toolbarButtonColor)
                        
                }
                
            }
            
        }
        .sheet(isPresented: $isCalendarPresented) {
            
            PeriodPickerScreen(day: viewModel.pickerDay, period: viewModel.period, activityService: activityService, mealService: mealService, onSelect: { day, period in
                
                Task { await viewModel.select(day: day, period: period) }
                
            }, onToday: {
                
                Task { await viewModel.goToToday() }
                
            })
            .presentationDragIndicator(.visible)
            
        }
        // VoiceOver annonce le jour touché et ses valeurs
        .onChange(of: viewModel.selectedIndex) {
            
            if let announcement = viewModel.selectedAnnouncement { AccessibilityNotification.Announcement(announcement).post() }
            
        }
        // À l'ouverture de l'onglet, puis après chaque ajout
        .task(id: dataVersion) { await viewModel.load() }
        
    }
    
    private var calendarButton: some View {
        
        Button { isCalendarPresented = true } label: {
            
            AppImage.Icon.calendar.image
            
        }
        .accessibilityLabel("Choisir une période")
        
    }
    
    // Période sous le titre (« Cette semaine », « Semaine du 9 novembre »…) et « Aujourd'hui » pour revenir à la semaine en cours
    private var periodLine: some View {
        
        HStack {
            
            Text(viewModel.periodTitle)
                .zakfitFont(Styles.periodFont)
                .foregroundStyle(Styles.secondaryColor)
                
            Spacer()
            
            if viewModel.showsTodayButton {
                
                Button("Aujourd'hui") { Task { await viewModel.goToToday() } }
                    .zakfitFont(Styles.periodButtonFont)
                    .tint(Styles.accentColor)
                    
            }
            
        }
        
    }
    
    // NUTRITION : calories consommées, macros
    private var nutrition: some View {
        
        section("Nutrition") {
            
            HistoryChartCard(icon: .utensils, title: "Calories consommées", tone: .food, legend: legend("consommées", color: Styles.foodColor, hasGoal: !viewModel.calorieGoal.isEmpty)) {
                
                HistoryLineChart(days: viewModel.chartDays, value: \.kcal, goals: viewModel.calorieGoal, color: Styles.foodColor, selectedIndex: viewModel.selectedIndex, tooltip: viewModel.calorieTooltip, accessibilityLabel: "Calories consommées", accessibilityValue: viewModel.calorieAccessibilityValue, onTouch: touch, onAdjust: adjust)
                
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
                
                HistoryBarChart(days: viewModel.chartDays, goals: viewModel.minutesGoal, selectedIndex: viewModel.selectedIndex, tooltip: viewModel.minutesTooltip, accessibilityLabel: "Minutes d'activité", accessibilityValue: viewModel.minutesAccessibilityValue, onTouch: touch, onAdjust: adjust)
                
            }
            
            HistoryChartCard(icon: .flame, title: "Calories brûlées · cumul", tone: .activity, legend: legend("kcal brûlées", color: Styles.activityColor, hasGoal: viewModel.burnedGoal != nil)) {
                
                HistoryLineChart(days: viewModel.chartDays, value: { Double($0.burnedTotal) }, goals: viewModel.burnedGoal.map { [$0] } ?? [], color: Styles.activityColor, selectedIndex: viewModel.selectedIndex, tooltip: viewModel.burnedTooltip, accessibilityLabel: "Calories brûlées, cumul", accessibilityValue: viewModel.burnedAccessibilityValue, onTouch: touch, onAdjust: adjust)
                
            }
            
            HistoryChartCard(icon: .calendarCheck, title: viewModel.sessionsTitle, tone: .activity) {
                
                if viewModel.typeSlices.isEmpty {
                    
                    Text(viewModel.noSessionText)
                        .zakfitFont(Styles.emptyFont)
                        .foregroundStyle(Styles.secondaryColor)
                        
                } else {
                    
                    SessionsDonut(slices: viewModel.typeSlices, minutes: viewModel.typesMinutesText, sessions: viewModel.typesSessionsText)
                    
                }
                
            }
            
        }
        
    }
    
    private func touch(_ index: Int) {
        
        viewModel.touch(index: index)
        
    }
    
    private func adjust(_ forward: Bool) {
        
        viewModel.touchAdjacent(forward: forward)
        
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
    static let secondaryColor = AppColor.Text.secondary
    static let accentColor = AppColor.Accent.text
    static let periodFont = AppFont.Text.footnote
    static let periodButtonFont = AppFont.Text.subhead
    static let emptyFont = AppFont.Text.footnote
    // Boutons de la barre du haut : couleur de base ; orange quand une période ou un jour est choisi
    static let toolbarButtonColor = AppColor.Text.primary
    static let calendarActiveColor = AppColor.Accent.graphic
    
}

#Preview {
    
    NavigationStack { HistoryScreen(profileService: PreviewProfileService(), activityService: PreviewActivityService(), mealService: PreviewMealService()) }
    
}
