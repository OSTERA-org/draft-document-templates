#!/usr/bin/env perl
# Copyright 2026 OSTERA
#
# check-official-text.pl - Checks that the LaTeX templates have the same
# official text as official-text/, which is the master copy.
#
# Run it from anywhere in this repository, or with make check:
#
#   perl tools/check-official-text.pl
#
# Each LaTeX template has its own copy of the official text, in
# latex/<track>/template-text/official-text.tex. It has to have every text
# of official-text/common/ and of official-text/<track>/, with the same
# words, and no others. The name of a file is the name of its command, so
# official-text/common/annex-note.md is \OTTAnnexNote.
#
# Bold, italics, links, and line breaks make no difference. A command such
# as \DocURL is the same as a part in square brackets, such as [ 2027 ],
# because each document fills it in. Every other character has to be the
# same.
#
# It changes nothing. It needs only Perl, and ends with an error when
# something is different.

use strict;
use warnings;
use File::Basename qw(dirname basename);
use File::Spec;

my $filledIn = '[...]';    # the parts that each document fills in

chdir File::Spec->catdir(dirname(File::Spec->rel2abs($0)), File::Spec->updir) or die "error: cannot find the repository: $!\n";

my @templates = sort glob('latex/*/template-text/official-text.tex');
die "error: there is no latex/<track>/template-text/official-text.tex\n" unless @templates;
die "error: there are no files in official-text/common/\n" unless glob('official-text/common/*.md');

my $problems = 0;
foreach my $file (@templates) {
    my ($track) = $file =~ m{^latex/([^/]+)/};
    my ($texts, $lines) = readLatex($file);
    my $same = 0;
    foreach my $master (sort glob("official-text/common/*.md"), glob("official-text/$track/*.md")) {
        my $name = basename($master, '.md');
        next if lc $name eq 'readme';
        my $command = 'OTT' . join('', map { ucfirst } split /-/, $name);
        my $official = plainMarkdown(readFile($master));
        my $latex = delete $texts->{$command};
        if (!defined $latex) {
            problem($file, 1, "\\$command is missing. It is the text of $master");
        } elsif ($latex ne $official) {
            problem($file, $lines->{$command}, "\\$command is not the same as $master:" . differences($official, $latex));
        } else {
            $same++;
        }
    }
    foreach my $command (sort keys %$texts) {
        problem($file, $lines->{$command}, "\\$command has no file in official-text/common/ or official-text/$track/");
    }
    print "$file: $same texts are the same as official-text\n";
}

if ($problems) {
    print "\n$problems problem(s) found. official-text is the master copy, so change it first, and then the LaTeX.\n";
    exit 1;
}
exit 0;

# problem - Reports one problem, and, inside GitHub Actions, shows it on the
# pull request.
sub problem {
    my ($file, $line, $text) = @_;
    $problems++;
    print "$file, line $line:\n  $text\n\n";
    if ($ENV{GITHUB_ACTIONS}) {
        $text =~ s/%/%25/g;
        $text =~ s/\n/%0A/g;
        print "::error file=$file,line=$line\::$text\n";
    }
}

sub readFile {
    my ($path) = @_;
    open(my $in, '<:encoding(UTF-8)', $path) or die "error: cannot read $path: $!\n";
    local $/;
    my $text = <$in> // '';
    $text =~ s/\r\n?/\n/g;
    return $text;
}

# readLatex - Returns the text of each \OTT command in a file, and the line
# it starts on.
sub readLatex {
    my ($file) = @_;
    my $all = readFile($file);
    $all =~ s/(?<!\\)%.*//g;    # comments
    my (%texts, %lines);
    while ($all =~ /\\(?:re)?newcommand\*?\s*\{?\\(OTT[A-Za-z]+)\}?\s*\{/g) {
        my ($command, $start) = ($1, pos $all);
        $lines{$command} = 1 + (substr($all, 0, $-[0]) =~ tr/\n//);
        my $depth = 1;
        while ($depth && $all =~ /\\.|([{}])/gs) {
            $depth += $1 eq '{' ? 1 : -1 if defined $1;
        }
        die "error: $file, line $lines{$command}: the } of \\$command is missing\n" if $depth;
        $texts{$command} = plainLatex(substr($all, $start, pos($all) - 1 - $start));
    }
    return (\%texts, \%lines);
}

# plainLatex - Returns only the words of LaTeX text. A command that is not
# known here stays, so it is reported.
sub plainLatex {
    my ($text) = @_;
    $text =~ s/\{?\\Doc[A-Za-z]+(?:\{\})?\}?/$filledIn/g;
    1 while $text =~ s/\\(?:textbf|textit|emph|url)\{([^{}]*)\}/$1/g;
    $text =~ s/\\href\{[^{}]*\}\{([^{}]*)\}/$1/g;
    $text =~ s/``|''/"/g;
    $text =~ s/\\([&%\$#_{}])/$1/g;
    $text =~ s/~/ /g;
    return plain($text);
}

sub plainMarkdown {
    my ($text) = @_;
    $text =~ s/\*\*//g;
    $text =~ s/\\([[:punct:]])/$1/g;
    $text =~ s/\[\s[^\[\]]*\s\]/$filledIn/g;
    return plain($text);
}

sub plain {
    my ($text) = @_;
    $text =~ s/[\x{201c}\x{201d}]/"/g;
    $text =~ s/[\x{2018}\x{2019}]/'/g;
    $text =~ s/\s+/ /g;
    $text =~ s/^ | $//g;
    return $text;
}

# differences - Lists the words that are different, each with the words
# before it.
sub differences {
    my @old = split / /, $_[0];
    my @new = split / /, $_[1];
    # $length[$i][$k] is how many words of the rest of both are the same.
    my @length = map { [(0) x (@new + 1)] } 0 .. @old;
    for my $i (reverse 0 .. $#old) {
        for my $k (reverse 0 .. $#new) {
            $length[$i][$k] = $old[$i] eq $new[$k] ? $length[$i + 1][$k + 1] + 1
                : $length[$i + 1][$k] >= $length[$i][$k + 1] ? $length[$i + 1][$k] : $length[$i][$k + 1];
        }
    }
    my ($i, $k, $list) = (0, 0, '');
    while ($i < @old || $k < @new) {
        if ($i < @old && $k < @new && $old[$i] eq $new[$k]) {
            $i++;
            $k++;
            next;
        }
        my ($from, $at) = ($i, $k);
        while (($i < @old || $k < @new) && !($i < @old && $k < @new && $old[$i] eq $new[$k])) {
            if ($k >= @new || $i < @old && $length[$i + 1][$k] >= $length[$i][$k + 1]) { $i++ } else { $k++ }
        }
        my $before = $from ? 'after "' . join(' ', @old[($from > 6 ? $from - 6 : 0) .. $from - 1]) . '"' : 'at the start';
        $list .= "\n    $before\n      official: " . (join(' ', @old[$from .. $i - 1]) || '(nothing)')
            . "\n      LaTeX:    " . (join(' ', @new[$at .. $k - 1]) || '(nothing)');
    }
    utf8::encode($list);
    return $list;
}
