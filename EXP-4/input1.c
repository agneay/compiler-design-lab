#include <stdio.h>
#define MAX 5

/* Student grade calculator:
   reads marks and prints the average and grade */
float average(int marks[], int n);

int main()
{
    int marks[MAX] = {78, 92, 0x41, 017, 55};
    unsigned int count = 0;
    float avg;
    char grade = 'B';

    for (int i = 0; i < MAX; i++) {
        if (marks[i] >= 60 && marks[i] != 100)
            count++;
    }
    avg = average(marks, MAX);
    grade = (avg > 75.5) ? 'A' : grade;
    printf("Average = %.2f, Grade = %c\n", avg, grade);   // report
    return 0;
}

float average(int marks[], int n)
{
    long sum = 0L;
    for (int i = 0; i < n; i++)
        sum += marks[i];
    return (float) sum / n * 1.0e0;
}
