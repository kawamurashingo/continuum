use strict;
use warnings;
use Test::More tests => 6;
use JQ::Lite ();
use HTTP::API::Core ();
use JSON::PP ();
use HTTP::Tiny ();

diag("OS=$^O Perl=$] JQ=$JQ::Lite::VERSION HTTP=$HTTP::API::Core::VERSION JSON::PP=$JSON::PP::VERSION HTTP::Tiny=$HTTP::Tiny::VERSION");
my @calls;
my $client = HTTP::API::Core->new(
    base_url => 'https://example.invalid',
    transport => sub {
        my ($method, $url) = @_;
        push @calls, [$method, $url];
        return {
            status => 200, reason => 'OK',
            headers => { 'content-type' => 'application/json' },
            content => '{"items":[{"id":0},{"id":7}]}',
        };
    },
);
my $res = $client->get('/items');
is_deeply(\@calls, [['GET','https://example.invalid/items']], 'one GET to expected path');
is($res->status, 200, 'status preserved');
is_deeply($res->json, {items => [{id => 0},{id => 7}]}, 'HTTP JSON decoding');
my $jq = JQ::Lite->new;
is_deeply([$jq->run_query($res->content, '.items[].id')], [0,7], 'preserve zero and order');
is_deeply([$jq->run_query('{"items":[]}', '.items[].id')], [], 'empty stream');
# Synthetic documentation addresses, following the Robots-Validate use case.
my $prefixes = '{"prefixes":[{"ipv4Prefix":"192.0.2.0/24"},{"ipv6Prefix":"2001:db8::/32"}]}';
is_deeply([$jq->run_query($prefixes, '.prefixes[] | .ipv4Prefix // .ipv6Prefix')],
    ['192.0.2.0/24','2001:db8::/32'], 'IPv4 or IPv6 fallback');
