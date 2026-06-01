import Flutter
import UIKit

class NativeView: NSObject, FlutterPlatformView {
    private var _view: UIView
    private var _label: UILabel
    private var _button: UIButton
    private var _count: Int = 0

    init(
        frame: CGRect,
        viewIdentifier viewId: Int64,
        arguments args: Any?,
        binaryMessenger messenger: FlutterBinaryMessenger?
    ) {
        _view = UIView()
        _view.backgroundColor = .lightGray
        
        _label = UILabel()
        _label.text = "这是 iOS 原生视图 (id: \(viewId))"
        _label.textColor = .black
        _label.textAlignment = .center
        _label.font = UIFont.systemFont(ofSize: 18)
        
        _button = UIButton(type: .system)
        _button.setTitle("原生计数: \(_count)", for: .normal)
        
        super.init()
        
        _view.addSubview(_label)
        _view.addSubview(_button)
        
        _label.translatesAutoresizingMaskIntoConstraints = false
        _button.translatesAutoresizingMaskIntoConstraints = false
        
        NSLayoutConstraint.activate([
            _label.centerXAnchor.constraint(equalTo: _view.centerXAnchor),
            _label.topAnchor.constraint(equalTo: _view.topAnchor, constant: 20),
            _button.centerXAnchor.constraint(equalTo: _view.centerXAnchor),
            _button.topAnchor.constraint(equalTo: _label.bottomAnchor, constant: 20)
        ])
        
        _button.addTarget(self, action: #selector(onButtonClicked), for: .touchUpInside)
    }

    func view() -> UIView {
        return _view
    }
    
    @objc func onButtonClicked() {
        _count += 1
        _button.setTitle("原生计数: \(_count)", for: .normal)
    }
}
