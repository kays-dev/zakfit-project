// Activités (onglet 3) : carte de la semaine, puces de type et de durée, tri, une carte par séance de la période choisie (semaine en cours par défaut).
// La capsule en haut à droite réunit le calendrier (modale « Choisir une période ») et le « + » (ajout d'une séance).

import SwiftUI

struct ActivitiesScreen: View {
    
    @State private var viewModel: ActivitiesViewModel
    @State private var isCalendarPresented = false
    
    let activityService: any ActivityServicing
    let mealService: any MealServicing
    // Change après chaque ajout (menu « + » ou bouton de l'écran) : la période se recharge
    let dataVersion: Int
    let onAddActivity: () -> Void
    
    init(activityService: any ActivityServicing, mealService: any MealServicing, dataVersion: Int = 0, onAddActivity: @escaping () -> Void = { }) {
        
        _viewModel = State(initialValue: ActivitiesViewModel(service: activityService))
        self.activityService = activityService
        self.mealService = mealService
        self.dataVersion = dataVersion
        self.onAddActivity = onAddActivity
        
    }
    
    var body: some View {
        
        Group {
            
            switch viewModel.loadState {
                
            case .loading :
                LoadingView()
                
            case .failed(let message) :
                ErrorStateView(message: message) { Task { await viewModel.load() } }
                
            case .loaded :
                content
                
            }
            
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(Styles.background)
        .screenTitle("Activités")
        .toolbar {
            
            // Deux boutons natifs : iOS 26 les réunit dans une capsule en verre (maquette)
            ToolbarItemGroup(placement: .topBarTrailing) {
                
                // Orange (verre teinté) quand une autre période ou un autre jour est choisi
                if viewModel.isCalendarActive {
                    
                    calendarButton
                        .buttonStyle(.glassProminent)
                        .tint(Styles.calendarActiveColor)
                        .accessibilityAddTraits(.isSelected)
                        
                } else {
                    
                    calendarButton
                        .tint(Styles.toolbarButtonColor)
                        
                }
                
                Button(action: onAddActivity) {
                    
                    AppImage.Icon.plus.image
                    
                }
                .accessibilityLabel("Ajouter une séance")
                .tint(Styles.toolbarButtonColor)
                
            }
            
        }
        .sheet(isPresented: $isCalendarPresented) {
            
            PeriodPickerScreen(day: viewModel.day, period: viewModel.period, activityService: activityService, mealService: mealService, onSelect: { day, period in
                
                Task { await viewModel.select(day: day, period: period) }
                
            }, onToday: {
                
                Task { await viewModel.goToToday() }
                
            })
            .presentationDragIndicator(.visible)
            
        }
        // À l'ouverture de l'onglet, puis après chaque ajout
        .task(id: dataVersion) { await viewModel.load() }
        
    }
    
    // Bouton calendrier : modale « Choisir une période »
    private var calendarButton: some View {
        
        Button { isCalendarPresented = true } label: {
            
            AppImage.Icon.calendar.image
            
        }
        .accessibilityLabel("Choisir une période")
        
    }
    
    private var content: some View {
        
        ScrollView(.vertical, showsIndicators: false) {
            
            VStack(alignment: .leading, spacing: Styles.sectionSpacing) {
                
                if let periodTitle = viewModel.periodTitle {
                    
                    HStack {
                        
                        Text(periodTitle)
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
                
                ActivityWeekCard(bars: viewModel.bars, title: viewModel.weekTitle, sessions: viewModel.sessionsText, sessionsCaption: viewModel.sessionsCaption, minutes: viewModel.minutesText, minutesCaption: viewModel.minutesCaption)
                
                VStack(alignment: .leading, spacing: Styles.listSpacing) {
                    
                    filters
                    
                    HStack {
                        
                        Text(viewModel.countText)
                            .zakfitFont(Styles.countFont)
                            .foregroundStyle(Styles.secondaryColor)
                            
                        Spacer()
                        
                        sortMenu
                        
                    }
                    
                    if viewModel.activities.isEmpty {
                        
                        emptyCard
                        
                    } else {
                        
                        ForEach(viewModel.activities, id: \.id) { activity in
                            
                            ActivityCard(activity: activity)
                            
                        }
                        
                    }
                    
                }
                
            }
            .padding(.horizontal, Styles.padding)
            .padding(.top, Styles.topPadding)
            .padding(.bottom, Styles.bottomPadding)
            
        }
        .refreshable { await viewModel.load() }
        
    }
    
    // Puces : tous les types, les types déjà enregistrés, « ≥ 30 min » ; défilement horizontal
    private var filters: some View {
        
        ScrollView(.horizontal, showsIndicators: false) {
            
            HStack(spacing: Styles.chipSpacing) {
                
                Chip(title: "Tous types", isSelected: viewModel.typeID == nil) {
                    
                    Task { await viewModel.select(type: nil) }
                    
                }
                
                ForEach(viewModel.usedTypes) { type in
                    
                    Chip(title: type.title, icon: type.icon, isSelected: viewModel.typeID == type.id) {
                        
                        Task { await viewModel.select(type: type.id) }
                        
                    }
                    
                }
                
                Chip(title: "≥ \(ActivitiesViewModel.minDuration) min", isSelected: viewModel.isLongOnly) {
                    
                    Task { await viewModel.toggleLongOnly() }
                    
                }
                
            }
            
        }
        .scrollClipDisabled()
        
    }
    
    // Menu natif du tri : « Plus récentes ↓ »
    private var sortMenu: some View {
        
        Menu {
            
            Picker("Trier", selection: Binding(get: { viewModel.sort }, set: { sort in Task { await viewModel.select(sort: sort) } })) {
                
                ForEach(ActivitySort.allCases) { sort in
                    
                    Text(sort.title).tag(sort)
                    
                }
                
            }
            
        } label: {
            
            Text("\(viewModel.sort.title) ↓")
                .zakfitFont(Styles.countFont)
                .foregroundStyle(Styles.accentColor)
                
        }
        .accessibilityLabel("Trier : \(viewModel.sort.title)")
        
    }
    
    // Aucune séance (ou aucune pour cette période ou ces filtres) : pastille, phrase, « + Ajouter une séance »
    private var emptyCard: some View {
        
        VStack(spacing: Styles.emptySpacing) {
            
            IconChip(icon: .activity, isLarge: true, tone: .activity)
            
            Text(viewModel.emptyTitle)
                .zakfitFont(Styles.emptyTitleFont)
                .foregroundStyle(Styles.primaryColor)
                .multilineTextAlignment(.center)
                
            Text(viewModel.emptyMessage)
                .zakfitFont(Styles.emptyMessageFont)
                .foregroundStyle(Styles.secondaryColor)
                .multilineTextAlignment(.center)
                
            InlineButton(title: "Ajouter une séance", icon: .plus, style: .secondary, action: onAddActivity)
            
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, Styles.cardHorizontalPadding)
        .padding(.vertical, Styles.emptyVerticalPadding)
        .background(Styles.cardBackground, in: RoundedRectangle(cornerRadius: Styles.radius))
        
    }
    
}

fileprivate struct Styles {
    
    static let sectionSpacing = AppToken.Spacing.xl4
    static let listSpacing = AppToken.Spacing.l
    static let chipSpacing = AppToken.Spacing.xs
    static let emptySpacing = AppToken.Spacing.s
    static let padding = AppToken.Spacing.xl3
    // 32 visibles entre la ligne du titre et le contenu (maquettes) : la barre native compte déjà une dizaine de points
    static let topPadding = AppToken.Spacing.xl4
    // Place pour la barre d'onglets
    static let bottomPadding = AppToken.Size.tabBar + AppToken.Spacing.xl5
    static let cardHorizontalPadding = AppToken.Spacing.xl3
    static let emptyVerticalPadding = AppToken.Scale.primitive28
    static let radius = AppToken.Radius.card
    static let background = AppColor.Background.base
    static let cardBackground = AppColor.Background.surface
    static let periodFont = AppFont.Text.footnote
    static let periodButtonFont = AppFont.Text.subhead
    static let countFont = AppFont.Text.footnote
    static let emptyTitleFont = AppFont.Title.title2
    static let emptyMessageFont = AppFont.Text.footnote
    static let primaryColor = AppColor.Text.primary
    static let secondaryColor = AppColor.Text.secondary
    static let accentColor = AppColor.Accent.text
    // Boutons de la barre du haut : couleur de base, jamais l'orange de l'app
    static let toolbarButtonColor = AppColor.Text.primary
    // Calendrier quand une autre période est choisie (comme l'Historique)
    static let calendarActiveColor = AppColor.Accent.graphic
    
}

#Preview {
    
    NavigationStack { ActivitiesScreen(activityService: PreviewActivityService(), mealService: PreviewMealService()) }
    
}
