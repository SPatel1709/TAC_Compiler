#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "../include/type_table.h"
#include "../include/symbol_table.h"

extern FILE *yyin;
extern int yyparse();
extern char* my_strdup(const char *str);

static void init_base_types() {
    const char *typeNames[] = {"int", "float", "long", "double"};
    size_t typeSizes[] = {sizeof(int), sizeof(float), 8, 8};
    
    registeredTypeCount = 4;
    nextSymbolTableId = 1;
    
    for (int i = 0; i < 4; i++) {
        typeRegistry[i].kind = BASIC;
        typeRegistry[i].baseIndex = i;
        typeRegistry[i].dimCount = 1;
        typeRegistry[i].byteSize = typeSizes[i];
        typeRegistry[i].label = my_strdup(typeNames[i]);
    }
}

int main(int argc, char *argv[]) {
    init_base_types();
    
    if (argc > 1 && !(yyin = fopen(argv[1], "r"))) {
        fprintf(stderr, "Cannot open file: %s\n", argv[1]);
        return 1;
    }
    
    return yyparse();
}
