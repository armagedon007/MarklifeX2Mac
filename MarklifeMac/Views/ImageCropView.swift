import SwiftUI
import AppKit

struct ImageCropView: NSViewRepresentable {
    let image: NSImage
    @Binding var cropRect: CGRect?
    
    func makeNSView(context: Context) -> CropImageView {
        let view = CropImageView(image: image)
        view.onCropRectChanged = { rect in
            cropRect = rect
        }
        return view
    }
    
    func updateNSView(_ nsView: CropImageView, context: Context) {}
}

class CropImageView: NSView {
    private let imageView: NSImageView
    private var cropOverlay: CropOverlayView?
    var onCropRectChanged: ((CGRect) -> Void)?
    
    init(image: NSImage) {
        self.imageView = NSImageView(image: image)
        super.init(frame: .zero)
        
        imageView.imageScaling = .scaleProportionallyUpOrDown
        addSubview(imageView)
        
        let overlay = CropOverlayView()
        overlay.onRectChanged = { [weak self] rect in
            self?.onCropRectChanged?(rect)
        }
        addSubview(overlay)
        self.cropOverlay = overlay
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    override func layout() {
        super.layout()
        imageView.frame = bounds
        cropOverlay?.frame = bounds
    }
}

class CropOverlayView: NSView {
    private var cropRect: CGRect
    private var isDragging = false
    private var dragStartPoint: CGPoint = .zero
    private var resizeHandle: ResizeHandle?
    var onRectChanged: ((CGRect) -> Void)?
    
    enum ResizeHandle {
        case topLeft, topRight, bottomLeft, bottomRight
        case top, bottom, left, right
        case move
    }
    
    override init(frame: NSRect) {
        // Начальная рамка - 80% от размера
        self.cropRect = CGRect(x: 0.1, y: 0.1, width: 0.8, height: 0.8)
        super.init(frame: frame)
        self.wantsLayer = true
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)
        
        guard let context = NSGraphicsContext.current?.cgContext else { return }
        
        // Преобразуем относительные координаты в абсолютные
        let rect = CGRect(
            x: bounds.width * cropRect.origin.x,
            y: bounds.height * cropRect.origin.y,
            width: bounds.width * cropRect.width,
            height: bounds.height * cropRect.height
        )
        
        // Затемнение вне рамки
        context.setFillColor(NSColor.black.withAlphaComponent(0.5).cgColor)
        context.fill(bounds)
        context.setBlendMode(.clear)
        context.fill(rect)
        context.setBlendMode(.normal)
        
        // Рамка обрезки
        context.setStrokeColor(NSColor.white.cgColor)
        context.setLineWidth(2)
        context.stroke(rect)
        
        // Сетка 3x3
        context.setStrokeColor(NSColor.white.withAlphaComponent(0.5).cgColor)
        context.setLineWidth(1)
        
        // Вертикальные линии
        for i in 1...2 {
            let x = rect.minX + rect.width * CGFloat(i) / 3
            context.move(to: CGPoint(x: x, y: rect.minY))
            context.addLine(to: CGPoint(x: x, y: rect.maxY))
        }
        
        // Горизонтальные линии
        for i in 1...2 {
            let y = rect.minY + rect.height * CGFloat(i) / 3
            context.move(to: CGPoint(x: rect.minX, y: y))
            context.addLine(to: CGPoint(x: rect.maxX, y: y))
        }
        context.strokePath()
        
        // Угловые маркеры
        let handleSize: CGFloat = 20
        context.setFillColor(NSColor.white.cgColor)
        
        let corners = [
            CGPoint(x: rect.minX, y: rect.minY),
            CGPoint(x: rect.maxX, y: rect.minY),
            CGPoint(x: rect.minX, y: rect.maxY),
            CGPoint(x: rect.maxX, y: rect.maxY)
        ]
        
        for corner in corners {
            let handleRect = CGRect(
                x: corner.x - handleSize / 2,
                y: corner.y - handleSize / 2,
                width: handleSize,
                height: handleSize
            )
            context.fillEllipse(in: handleRect)
        }
    }
    
    override func mouseDown(with event: NSEvent) {
        let point = convert(event.locationInWindow, from: nil)
        dragStartPoint = point
        resizeHandle = getHandleAt(point)
        isDragging = true
    }
    
    override func mouseDragged(with event: NSEvent) {
        guard isDragging else { return }
        
        let point = convert(event.locationInWindow, from: nil)
        let delta = CGPoint(
            x: (point.x - dragStartPoint.x) / bounds.width,
            y: (point.y - dragStartPoint.y) / bounds.height
        )
        
        var newRect = cropRect
        
        switch resizeHandle {
        case .move:
            newRect.origin.x += delta.x
            newRect.origin.y += delta.y
        case .topLeft:
            newRect.origin.x += delta.x
            newRect.origin.y += delta.y
            newRect.size.width -= delta.x
            newRect.size.height -= delta.y
        case .topRight:
            newRect.origin.y += delta.y
            newRect.size.width += delta.x
            newRect.size.height -= delta.y
        case .bottomLeft:
            newRect.origin.x += delta.x
            newRect.size.width -= delta.x
            newRect.size.height += delta.y
        case .bottomRight:
            newRect.size.width += delta.x
            newRect.size.height += delta.y
        case .left:
            newRect.origin.x += delta.x
            newRect.size.width -= delta.x
        case .right:
            newRect.size.width += delta.x
        case .top:
            newRect.origin.y += delta.y
            newRect.size.height -= delta.y
        case .bottom:
            newRect.size.height += delta.y
        case .none:
            break
        }
        
        // Ограничения
        newRect.origin.x = max(0, min(1 - newRect.width, newRect.origin.x))
        newRect.origin.y = max(0, min(1 - newRect.height, newRect.origin.y))
        newRect.size.width = max(0.1, min(1 - newRect.origin.x, newRect.size.width))
        newRect.size.height = max(0.1, min(1 - newRect.origin.y, newRect.size.height))
        
        cropRect = newRect
        dragStartPoint = point
        needsDisplay = true
        onRectChanged?(cropRect)
    }
    
    override func mouseUp(with event: NSEvent) {
        isDragging = false
        resizeHandle = nil
    }
    
    private func getHandleAt(_ point: CGPoint) -> ResizeHandle? {
        let rect = CGRect(
            x: bounds.width * cropRect.origin.x,
            y: bounds.height * cropRect.origin.y,
            width: bounds.width * cropRect.width,
            height: bounds.height * cropRect.height
        )
        
        let handleSize: CGFloat = 30
        
        // Проверка углов
        if CGRect(x: rect.minX - handleSize/2, y: rect.minY - handleSize/2, width: handleSize, height: handleSize).contains(point) {
            return .topLeft
        }
        if CGRect(x: rect.maxX - handleSize/2, y: rect.minY - handleSize/2, width: handleSize, height: handleSize).contains(point) {
            return .topRight
        }
        if CGRect(x: rect.minX - handleSize/2, y: rect.maxY - handleSize/2, width: handleSize, height: handleSize).contains(point) {
            return .bottomLeft
        }
        if CGRect(x: rect.maxX - handleSize/2, y: rect.maxY - handleSize/2, width: handleSize, height: handleSize).contains(point) {
            return .bottomRight
        }
        
        // Проверка сторон
        if abs(point.x - rect.minX) < 10 && point.y > rect.minY && point.y < rect.maxY {
            return .left
        }
        if abs(point.x - rect.maxX) < 10 && point.y > rect.minY && point.y < rect.maxY {
            return .right
        }
        if abs(point.y - rect.minY) < 10 && point.x > rect.minX && point.x < rect.maxX {
            return .top
        }
        if abs(point.y - rect.maxY) < 10 && point.x > rect.minX && point.x < rect.maxX {
            return .bottom
        }
        
        // Внутри рамки - перемещение
        if rect.contains(point) {
            return .move
        }
        
        return nil
    }
}
