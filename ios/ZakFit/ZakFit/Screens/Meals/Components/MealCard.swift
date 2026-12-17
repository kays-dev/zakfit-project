// Carte d'un repas du journal (composant MealCard), en section de List : pastille et titre, total en kcal, une ligne par aliment, séparateur ; aujourd'hui « + Ajouter un aliment » et la poubelle, un autre jour « Supprimer » centré.
// Toucher une ligne l'ouvre dans la fiche de l'aliment ; la glisser vers la gauche montre « Retirer » (action native, lue par VoiceOver).

import SwiftUI

struct MealCard: View {
    
    let meal: MealResponse
    // nil : pas d'ajout (un autre jour qu'aujourd'hui)
    let onAdd: (() -> Void)?
    let onOpen: (MealItemResponse) -> Void
    let onRemove: (MealItemResponse) -> Void
    let onDelete: () -> Void
    
    @Environment(\.displayScale) private var displayScale
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    
    var body: some View {
        
        // Rendue une fois pour toutes les lignes de la carte
        let removeImage = removeImage
        
        Section {
            
            HStack {
                
                HStack(spacing: Styles.spacing) {
                    
                    IconChip(icon: meal.mealType.icon)
                    
                    Text(meal.mealType.name)
                        .zakfitFont(Styles.titleFont)
                        .foregroundStyle(Styles.primaryColor)
                        .accessibilityAddTraits(.isHeader)
                        
                }
                
                Spacer()
                
                kcal(meal.total.kcal, color: Styles.secondaryColor)
                
            }
            .listRowInsets(Styles.headerInsets)
            
            ForEach(meal.items) { item in
                
                Button { onOpen(item) } label: {
                    
                    HStack {
                        
                        VStack(alignment: .leading, spacing: Styles.lineSpacing) {
                            
                            Text(item.foodName)
                                .zakfitFont(Styles.nameFont)
                                .foregroundStyle(Styles.primaryColor)
                                
                            Text(item.portionText)
                                .zakfitFont(Styles.portionFont)
                                .foregroundStyle(Styles.secondaryColor)
                                
                        }
                        
                        Spacer(minLength: Styles.spacing)
                        
                        kcal(item.nutrients.kcal, color: Styles.primaryColor)
                        
                    }
                    .contentShape(Rectangle())
                    
                }
                .buttonStyle(.plain)
                .accessibilityElement(children: .combine)
                .accessibilityHint("Ouvre la fiche pour modifier la quantité ou le repas")
                .listRowInsets(Styles.itemInsets)
                .swipeActions(edge: .trailing) {
                    
                    // Sans fond (le fond de la page), poubelle et « Retirer » en rouge : dessinés dans une image (iOS écrit le titre d'une action en blanc)
                    Button(role: .destructive) { onRemove(item) } label: {
                        
                        Label { Text("Retirer") } icon: { removeImage }
                        
                    }
                    .labelStyle(.iconOnly)
                    .tint(Styles.swipeBackground)
                    
                }
                
            }
            
            VStack(spacing: Styles.footerSpacing) {
                
                Rectangle()
                    .fill(Styles.divider)
                    .frame(height: Styles.dividerHeight)
                    
                // Aujourd'hui : « + Ajouter un aliment » et la poubelle ; un autre jour : « Supprimer » centré (F35)
                if let onAdd {
                    
                    HStack {
                        
                        InlineButton(title: "Ajouter un aliment", icon: .plus, action: onAdd)
                            .accessibilityLabel("Ajouter un aliment \(meal.mealType.destination)")
                            
                        Spacer()
                        
                        Button(action: onDelete) {
                            
                            AppImage.Icon.trash.image
                                .resizable()
                                .scaledToFit()
                                .frame(width: Styles.iconSize, height: Styles.iconSize)
                                .frame(width: Styles.touchSize, height: Styles.touchSize)
                                .contentShape(Rectangle())
                                
                        }
                        .buttonStyle(.plain)
                        .foregroundStyle(Styles.dangerColor)
                        .accessibilityLabel("Supprimer le repas")
                        
                    }
                    
                } else {
                    
                    InlineButton(title: "Supprimer", icon: .trash, style: .danger, action: onDelete)
                        .accessibilityLabel("Supprimer le repas")
                        .frame(maxWidth: .infinity)
                        
                }
                
            }
            .listRowInsets(Styles.footerInsets)
            
        }
        .listRowBackground(Styles.background)
        .listRowSeparator(.hidden)
        
    }
    
    // Poubelle et « Retirer » en rouge, rendues en image couleur (gardée telle quelle par l'action native)
    private var removeImage: Image {
        
        let content = VStack(spacing: Styles.lineSpacing) {
            
            AppImage.Icon.trash.image
                .resizable()
                .scaledToFit()
                .frame(width: Styles.iconSize, height: Styles.iconSize)
                
            Text("Retirer")
                .zakfitFont(Styles.portionFont)
                
        }
        .foregroundStyle(Styles.dangerColor)
        .environment(\.colorScheme, colorScheme)
        // Suit la taille du texte, plafonnée à la place de l'action
        .environment(\.dynamicTypeSize, min(dynamicTypeSize, Styles.maxTypeSize))
        
        let renderer = ImageRenderer(content: content)
        renderer.scale = displayScale
        
        guard let image = renderer.uiImage else { return AppImage.Icon.trash.image }
        
        return Image(uiImage: image.withRenderingMode(.alwaysOriginal))
        
    }
    
    // « 420 kcal » : chiffre Doto, unité SF Pro
    private func kcal(_ value: Double, color: Color) -> some View {
        
        HStack(alignment: .firstTextBaseline, spacing: Styles.lineSpacing) {
            
            Text("\(Int(value.rounded()))")
                .zakfitFont(Styles.numberFont)
                
            Text("kcal")
                .zakfitFont(Styles.unitFont)
                
        }
        .foregroundStyle(color)
        .accessibilityElement(children: .combine)
        
    }
    
}

fileprivate struct Styles {
    
    static let spacing = AppToken.Spacing.s
    static let lineSpacing = AppToken.Spacing.xs3
    static let footerSpacing = AppToken.Spacing.s
    static let horizontalPadding = AppToken.Spacing.xl3
    static let verticalPadding = AppToken.Spacing.l
    static let itemPadding = AppToken.Spacing.xs
    // Haut et bas de la carte : marge de la maquette ; lignes : 4 pt de part et d'autre (maquette)
    static let headerInsets = EdgeInsets(top: verticalPadding, leading: horizontalPadding, bottom: itemPadding, trailing: horizontalPadding)
    static let itemInsets = EdgeInsets(top: itemPadding, leading: horizontalPadding, bottom: itemPadding, trailing: horizontalPadding)
    static let footerInsets = EdgeInsets(top: itemPadding, leading: horizontalPadding, bottom: verticalPadding, trailing: horizontalPadding)
    static let iconSize = AppToken.Size.iconSmall
    static let touchSize = AppToken.Size.touchTarget
    static let dividerHeight = AppToken.Border.thin
    static let background = AppColor.Background.surface
    // Action « Retirer » sans fond : on voit le fond de la page
    static let swipeBackground = Color.clear
    static let divider = AppColor.Border.divider
    static let titleFont = AppFont.Title.title2
    static let nameFont = AppFont.Text.body
    static let portionFont = AppFont.Text.caption
    static let numberFont = AppFont.Number.numberM
    static let unitFont = AppFont.Text.footnote
    static let primaryColor = AppColor.Text.primary
    static let secondaryColor = AppColor.Text.secondary
    static let dangerColor = AppColor.Status.dangerText
    static let maxTypeSize = DynamicTypeSize.accessibility1
    
}

#Preview {
    
    List {
        
        MealCard(meal: PreviewMealService.meals[0], onAdd: { }, onOpen: { _ in }, onRemove: { _ in }, onDelete: { })
        // Un autre jour : « Supprimer » centré
        MealCard(meal: PreviewMealService.meals[1], onAdd: nil, onOpen: { _ in }, onRemove: { _ in }, onDelete: { })
        
    }
    .scrollContentBackground(.hidden)
    .background(AppColor.Background.base)
    
}
