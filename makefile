CC = gcc
CFLAGS = -I./include
SRC = src
BUILD = build


SOURCES = $(wildcard $(SRC)/*.c)
OBJECTS = $(SOURCES:$(SRC)/%.c=$(BUILD)/%.o)

PARSER = $(BUILD)/y.tab.c
LEXER = $(BUILD)/lex.yy.c
TARGET = $(BUILD)/parser.exe

all: $(TARGET) run

$(TARGET): $(PARSER) $(LEXER) $(OBJECTS)
	@$(CC) $(CFLAGS) -o $(TARGET) $(PARSER) $(LEXER) $(OBJECTS)

$(PARSER) $(BUILD)/y.tab.h: $(SRC)/parser.y | $(BUILD)
	yacc -d $(SRC)/parser.y
	-@mv y.tab.* $(BUILD)/

$(LEXER): $(SRC)/lexer.l $(BUILD)/y.tab.h | $(BUILD)
	@lex $(SRC)/lexer.l
	-@mv lex.yy.c $(LEXER)

$(BUILD)/%.o: $(SRC)/%.c | $(BUILD)
	@$(CC) $(CFLAGS) -c $(SRC)/$*.c -o $(BUILD)/$*.o

$(BUILD):
	-@mkdir -p $(BUILD)

run: $(TARGET)
	$(TARGET) code.c

clean:
	-@rm -rf $(BUILD)

.PHONY: all run clean