import sys
import torch
from PIL import Image
from torchvision.models import resnet18, ResNet18_Weights

weights = ResNet18_Weights.DEFAULT
model = resnet18(weights=weights).eval()
preprocess = weights.transforms()

img = Image.open(sys.argv[1]).convert("RGB")
x = preprocess(img).unsqueeze(0)

with torch.no_grad():
    probs = model(x).softmax(1)[0]

top = probs.topk(3)
for p, i in zip(top.values, top.indices):
    print(f"{weights.meta['categories'][i]}: {p:.1%}")