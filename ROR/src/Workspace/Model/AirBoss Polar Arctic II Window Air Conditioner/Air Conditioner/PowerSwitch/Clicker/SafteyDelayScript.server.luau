function onClicked()
script.Parent.ClickDetector.MaxActivationDistance = 0
wait(2)
script.Parent.ClickDetector.MaxActivationDistance = 12
end
script.Parent.ClickDetector.MouseClick:connect(onClicked)
