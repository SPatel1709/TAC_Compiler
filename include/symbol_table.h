#ifndef SYMBOL_TABLE_H
#define SYMBOL_TABLE_H

#define TABLE_MAX   64
#define ENTRY_MAX 1024

typedef struct {
    char *id;
    int typeIdx;
    int offset;
} SymbolEntry_t;

extern SymbolEntry_t symbolRegistry[TABLE_MAX][ENTRY_MAX];
extern int symbolCount[TABLE_MAX];
extern int symbolTableWidth[TABLE_MAX];
extern int nextSymbolTableId;

// symbol table functions

//understandable function names no comments.
int lookup_symbol(char *name, int tableIdx);
void insert_symbol(char *name, int typeIdx, int tableIdx);
void print_symbol_table(int tableIdx, const char* tableName);
void print_all_symbol_tables(void);

#endif // SYMBOL_TABLE_H
