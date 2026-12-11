// Ajouter une activité (modale .sheet, depuis le menu « + ») : étape 1 le sport, étape 2 la séance ; fermée après l'enregistrement.

import SwiftUI

struct AddActivityScreen: View {
    
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel: AddActivityViewModel
    @FocusState private var focusedField: AddActivityViewModel.Field?
    
    // Prévient l'écran d'origine, qui affiche la confirmation
    private let onAdded: (ActivityResponse) -> Void
    
    init(activityService: any ActivityServicing, onAdded: @escaping (ActivityResponse) -> Void = { _ in }) {
        
        _viewModel = State(initialValue: AddActivityViewModel(service: activityService))
        self.onAdded = onAdded
        
    }
    
    var body: some View {
        
        NavigationStack {
            
            VStack(spacing: Styles.none) {
                
                ScrollView(.vertical, showsIndicators: false) {
                    
                    VStack(alignment: .leading, spacing: Styles.spacing) {
                        
                        if viewModel.step == 1 {
                            
                            sportStep
                            
                        } else {
                            
                            sessionStep
                            
                        }
                        
                    }
                    .padding(.horizontal, Styles.padding)
                    .padding(.bottom, Styles.padding)
                    
                }
                .scrollDismissesKeyboard(.interactively)
                
                bottomBar
                
            }
            .background { Styles.background.ignoresSafeArea() }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                
                // Étape en Doto, au centre
                ToolbarItem(placement: .principal) {
                    
                    Text("Étape \(viewModel.step)/\(AddActivityViewModel.lastStep)")
                        .zakfitFont(Styles.stepFont)
                        .foregroundStyle(Styles.stepColor)
                    
                }
                
                // Fermeture native (croix système, verre d'iOS 26)
                ToolbarItem(placement: .topBarTrailing) {
                    
                    Button(role: .close) { dismiss() }
                        .accessibilityLabel("Fermer")
                        .tint(Styles.toolbarButtonColor)
                    
                }
                
            }
            
        }
        .task { await viewModel.load() }
        .onChange(of: viewModel.addedActivity) { _, activity in
            
            guard let activity else { return }
            
            onAdded(activity)
            dismiss()
            
        }
        .onChange(of: focusedField) { previous, _ in
            
            // Un champ quitté affiche son message s'il est faux
            if let previous { viewModel.leave(previous) }
            
        }
        .animation(.easeInOut(duration: Styles.animationDuration), value: viewModel.step)
        
    }
    
    // ÉTAPE 1 : le sport
    private var sportStep: some View {
        
        VStack(alignment: .leading, spacing: Styles.spacing) {
            
            header(title: "Quel sport ?", subtitle: "Choisis le type de ta séance.")
            
            // Recherche dans la liste des sports
            HStack(spacing: Styles.innerSpacing) {
                
                AppImage.Icon.search.image
                    .resizable()
                    .scaledToFit()
                    .frame(width: Styles.iconSize, height: Styles.iconSize)
                    .foregroundStyle(Styles.secondaryColor)
                    .accessibilityHidden(true)
                
                TextField("Rechercher un sport", text: $viewModel.searchText)
                    .zakfitFont(Styles.valueFont)
                    .autocorrectionDisabled()
                    .accessibilityLabel("Rechercher un sport")
                
            }
            .padding(.horizontal, Styles.fieldPadding)
            .frame(minHeight: Styles.fieldHeight)
            .background(Styles.fieldFill, in: RoundedRectangle(cornerRadius: Styles.fieldRadius))
            .overlay(RoundedRectangle(cornerRadius: Styles.fieldRadius).stroke(Styles.fieldBorder, lineWidth: AppToken.Border.thin))
            
            switch viewModel.loadState {
                
            case .loading :
                LoadingView(message: "Chargement des sports…")
                    .frame(minHeight: Styles.stateHeight)
                
            case .failed(let message) :
                ErrorStateView(message: message) {
                    
                    Task { await viewModel.load() }
                    
                }
                .frame(minHeight: Styles.stateHeight)
                
            case .loaded :
                
                if viewModel.hasNoTypes {
                    
                    Text("Aucun sport disponible pour l'instant.")
                        .zakfitFont(Styles.noteFont)
                        .foregroundStyle(Styles.secondaryColor)
                    
                } else if viewModel.isSearchEmpty {
                    
                    Text("Aucun sport ne correspond à « \(viewModel.searchText) ».")
                        .zakfitFont(Styles.noteFont)
                        .foregroundStyle(Styles.secondaryColor)
                    
                } else {
                    
                    VStack(spacing: Styles.rowSpacing) {
                        
                        ForEach(viewModel.filteredTypes) { type in
                            
                            ChoiceRow(title: type.title, isSelected: viewModel.selectedType == type) {
                                
                                viewModel.select(type)
                                
                            }
                            
                        }
                        
                    }
                    
                }
                
            }
            
        }
        
    }
    
    // ÉTAPE 2 : la séance
    private var sessionStep: some View {
        
        VStack(alignment: .leading, spacing: Styles.spacing) {
            
            header(title: "Ta séance", subtitle: "Quand et combien de temps ? Les calories sont facultatives.")
            
            // Date et heure : sélecteur natif, jamais dans le futur
            VStack(alignment: .leading, spacing: Styles.labelSpacing) {
                
                Text("Date et heure")
                    .zakfitFont(Styles.labelFont)
                    .foregroundStyle(Styles.secondaryColor)
                
                HStack {
                    
                    DatePicker("Date et heure", selection: $viewModel.performedAt, in: ...Date(), displayedComponents: [.date, .hourAndMinute])
                        .labelsHidden()
                        .environment(\.locale, Locale(identifier: "fr_FR"))
                        .tint(Styles.datePickerTint)
                    
                    Spacer()
                    
                    AppImage.Icon.calendar.image
                        .resizable()
                        .scaledToFit()
                        .frame(width: Styles.iconSize, height: Styles.iconSize)
                        .foregroundStyle(Styles.secondaryColor)
                        .accessibilityHidden(true)
                    
                }
                .padding(.horizontal, Styles.fieldPadding)
                .frame(minHeight: Styles.fieldHeight)
                .background(Styles.fieldFill, in: RoundedRectangle(cornerRadius: Styles.fieldRadius))
                .overlay(RoundedRectangle(cornerRadius: Styles.fieldRadius).stroke(Styles.fieldBorder, lineWidth: AppToken.Border.thin))
                
            }
            
            FormField(label: "Durée", icon: .timer, placeholder: "En minutes", text: $viewModel.durationText, keyboard: .numberPad, unit: "min", isValid: viewModel.isValid(.duration), error: viewModel.error(for: .duration))
                .focused($focusedField, equals: .duration)
            
            FormField(label: "Calories brûlées (facultatif)", icon: .flame, placeholder: "Si tu les connais", text: $viewModel.caloriesText, keyboard: .numberPad, unit: "kcal", error: viewModel.error(for: .calories))
                .focused($focusedField, equals: .calories)
            
            Text("Sans calories, la séance compte dans tes séances et tes minutes, pas dans les kcal brûlées.")
                .zakfitFont(Styles.noteFont)
                .foregroundStyle(Styles.secondaryColor)
            
            if let message = viewModel.errorMessage {
                
                ErrorBanner(title: "Séance non enregistrée", message: message)
                
            }
            
        }
        
    }
    
    // Bas de la feuille : retour (étape 2) et bouton principal
    private var bottomBar: some View {
        
        HStack(spacing: Styles.innerSpacing) {
            
            if viewModel.step > 1 {
                
                // Retour à l'étape précédente : bouton rond natif en verre
                Button { viewModel.back() } label: {
                    
                    AppImage.Icon.chevronLeft.image
                        .frame(width: Styles.backButtonSize, height: Styles.backButtonSize)
                    
                }
                .buttonStyle(.glass)
                .buttonBorderShape(.circle)
                .tint(Styles.toolbarButtonColor)
                .accessibilityLabel("Étape précédente")
                
            }
            
            AppButton(title: viewModel.primaryButtonTitle, isLoading: viewModel.isSaving) {
                
                focusedField = nil
                Task { await viewModel.next() }
                
            }
            .disabled(!viewModel.canContinue)
            
        }
        .padding(.horizontal, Styles.padding)
        .padding(.vertical, Styles.innerSpacing)
        
    }
    
    // Titre de l'étape (serif) et phrase d'aide
    private func header(title: String, subtitle: String) -> some View {
        
        VStack(alignment: .leading, spacing: Styles.labelSpacing) {
            
            Text(title)
                .zakfitFont(Styles.titleFont)
                .foregroundStyle(Styles.titleColor)
                .accessibilityAddTraits(.isHeader)
            
            Text(subtitle)
                .zakfitFont(Styles.subtitleFont)
                .foregroundStyle(Styles.secondaryColor)
            
        }
        
    }
    
}

fileprivate struct Styles {
    
    static let none = AppToken.Spacing.none
    static let spacing = AppToken.Spacing.l
    static let innerSpacing = AppToken.Spacing.s
    static let rowSpacing = AppToken.Spacing.xs2
    static let labelSpacing = AppToken.Spacing.xs2
    static let padding = AppToken.Spacing.xl3
    static let fieldPadding = AppToken.Spacing.l
    static let fieldHeight = AppToken.Size.field
    static let fieldRadius = AppToken.Radius.field
    static let fieldFill = AppColor.Field.fill
    static let fieldBorder = AppColor.Border.field
    static let iconSize = AppToken.Size.iconSmall
    static let backButtonSize = AppToken.Size.touchTarget
    static let stateHeight = AppToken.Scale.primitive240
    static let background = AppColor.Background.raised
    static let titleFont = AppFont.Title.title1
    static let titleColor = AppColor.Text.primary
    static let subtitleFont = AppFont.Text.body
    static let labelFont = AppFont.Text.subhead
    static let valueFont = AppFont.Text.body
    static let noteFont = AppFont.Text.footnote
    static let secondaryColor = AppColor.Text.secondary
    static let stepFont = AppFont.Number.label
    static let stepColor = AppColor.Text.secondary
    static let datePickerTint = AppColor.Accent.graphic
    static let animationDuration = AppToken.Animation.base
    // Boutons de la barre du haut : couleur de base, jamais l'orange de l'app
    static let toolbarButtonColor = AppColor.Text.primary
    
}

#Preview {
    
    AddActivityScreen(activityService: PreviewActivityService())
    
}
