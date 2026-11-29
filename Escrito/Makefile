MAIN = main
TEX = $(MAIN).tex
PDF = $(MAIN).pdf

LATEXMK = latexmk
FLAGS = -pdf -interaction=nonstopmode -halt-on-error -synctex=1

.PHONY: all $(PDF) watch view clean distclean

# Delega a latexmk la detección de cambios en cualquier subarchivo o figura
all: $(PDF) view

$(PDF):
	$(LATEXMK) $(FLAGS) $(TEX)

# Modo en vivo: recompila al instante cada vez que guardas un archivo
watch:
	$(LATEXMK) $(FLAGS) -pvc $(TEX)

# Abre el PDF solo si no está abierto ya
view:
	@if ! pgrep -f "$(PDF)" > /dev/null; then \
		xdg-open "$(PDF)" >/dev/null 2>&1 & \
	fi

clean:
	$(LATEXMK) -c

distclean:
	$(LATEXMK) -C
