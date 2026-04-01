#ifndef LIST_H
#define LIST_H

// list node for control flow productions
typedef struct List_s{
    int instrNumber;
    struct List_s* nextNode;
} List_t;

#endif
