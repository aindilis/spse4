#!/bin/bash
# SPSE4 documentation build script: spse4.tex (the master) -> spse4.pdf.
set -e
cd "$(dirname "$0")"
if command -v latexmk >/dev/null 2>&1; then
    latexmk -pdf -interaction=nonstopmode spse4.tex
    latexmk -c
else
    pdflatex -interaction=nonstopmode spse4.tex
    bibtex spse4
    pdflatex -interaction=nonstopmode spse4.tex
    pdflatex -interaction=nonstopmode spse4.tex
fi
echo "Built docs/spse4.pdf"
